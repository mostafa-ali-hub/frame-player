/// Dart-side player controller.
///
/// Owns the [PlayerApi] channel, polls position while playing, persists
/// resume positions, records history, and runs the sleep timer.
/// It never holds video bytes and never recreates the native player:
/// the single ExoPlayer instance lives in [PlayerService] (Kotlin).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/core/di/app_providers.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/app_settings.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/domain/repositories/repositories.dart';
import 'package:frame/core/errors/failures.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/player/player_state.dart';
import 'package:frame/core/player/subtitle_cues.dart';

/// Poll interval for position while playing.
const Duration _positionPollInterval = Duration(milliseconds: 250);

/// Delay after which idle controls auto-hide.
const Duration _controlsAutoHide = Duration(seconds: 4);

class PlayerController extends Notifier<PlayerUiState> {
  late final PlayerApi _api;
  late final VideoRepository _videos;

  /// Bumped by every load; an older load never writes state over a newer one.
  int _loadGeneration = 0;

  Timer? _pollTimer;
  Timer? _hideTimer;
  Timer? _sleepTimer;
  Timer? _fadeTimer;
  DateTime? _sleepEndsAt;
  List<SubtitleCue> _nativeCues = <SubtitleCue>[];
  List<SubtitleCue> _secondCues = <SubtitleCue>[];

  @override
  PlayerUiState build() {
    _api = ref.watch(playerApiProvider);
    _videos = ref.watch(videoRepositoryProvider);
    ref.onDispose(() {
      _pollTimer?.cancel();
      _hideTimer?.cancel();
      _sleepTimer?.cancel();
      _fadeTimer?.cancel();
    });
    return const PlayerUiState();
  }

  /// Loads [video] (with the rest of [queue] after it) and starts playback.
  /// Loads [video] and makes [queue] the playlist.
  ///
  /// The queue is the folder's own list, in the folder's order, and the file
  /// being opened keeps its place in it: that single rule is the source of
  /// truth for both [PlayerUiState.queue] and [PlayerUiState.queueIndex].
  /// Before, the file was prepended to the queue and the index was reset to 0
  /// on every load, which duplicated the folder and made next/previous unable
  /// to move. The file is only prepended when the caller's list does not
  /// contain it at all (a single file, or a file opened outside its folder).
  Future<void> load(
    Video video, {
    List<Video> queue = const <Video>[],
    bool resume = true,
  }) async {
    final int generation = ++_loadGeneration;
    state = state.copyWith(isLoading: true, clearError: true);

    final bool contained = queue.any((Video v) => v.id == video.id);
    final List<Video> fullQueue = contained
        ? queue
        : <Video>[video, ...queue.where((Video v) => v.id != video.id)];
    final int startIndex = fullQueue.indexWhere((Video v) => v.id == video.id);

    int startMs = 0;
    if (resume) {
      final int? saved = await _videos.resumePositionMs(video.id);
      if (saved != null && saved > 0 && saved < video.duration.inMilliseconds) {
        startMs = saved;
      }
    }
    if (generation != _loadGeneration) return;
    try {
      await _api.loadQueue(
        fullQueue.map((Video v) => v.uri).toList(),
        startIndex,
        startMs,
      );
      // A newer load started while this one was in flight: it owns the state.
      if (generation != _loadGeneration) return;
      state = state.copyWith(
        video: video,
        queue: fullQueue,
        queueIndex: startIndex,
        position: Duration(milliseconds: startMs),
        duration: video.duration,
        isLoading: false,
        isPlaying: true,
      );
      _nativeCues = <SubtitleCue>[];
      _secondCues = <SubtitleCue>[];
      await _restorePerFilePrefs(video);
      if (generation != _loadGeneration) return;
      await _autoLoadSidecar(video);
      if (generation != _loadGeneration) return;
      _startPolling();
      _armHideTimer();
      unawaited(_refreshTracks());
    } on Object catch (e) {
      if (generation != _loadGeneration) return;
      state = state.copyWith(
        isLoading: false,
        error: _mapError(e),
      );
    }
  }

  /// Pitch correction: on by default, remembered across sessions.
  Future<void> setPitchCorrection(bool enabled) async {
    await _api.setPitchCorrection(enabled);
    state = state.copyWith(pitchCorrection: enabled);
    await ref
        .read(settingsRepositoryProvider)
        .writeRaw('pitch_correction', enabled ? 'true' : 'false');
  }

  /// Audio only: the video track is disabled so playback survives the screen
  /// going off. It is one setting, owned by [AppSettings.audioOnly]: this and
  /// the switch in Settings write the same key, so the two can never disagree.
  Future<void> setAudioOnly(bool enabled) async {
    await _api.setAudioOnly(enabled);
    state = state.copyWith(audioOnly: enabled);
    final SettingsController settings =
        ref.read(settingsControllerProvider.notifier);
    if (ref.read(settingsControllerProvider).value == null) {
      // Never loaded yet: patching a default AppSettings would wipe the other
      // stored values, so read the real ones first.
      await settings.reload();
    }
    await settings.updateSettings(
      (AppSettings current) => current.copyWith(audioOnly: enabled),
    );
  }

  /// Applies the stored audio-only setting to the engine when a video opens.
  ///
  /// Off is the default, and off means "do not touch the player at all": the
  /// engine is only told when the setting is on, so a normal open path is the
  /// same one that played in 1.3.0.
  Future<void> restoreAudioOnly() async {
    AppSettings? settings = ref.read(settingsControllerProvider).value;
    settings ??= await ref.read(settingsRepositoryProvider).load();
    final bool enabled = settings.audioOnly;
    state = state.copyWith(audioOnly: enabled);
    if (!enabled) return;
    await _api.setAudioOnly(true);
  }

  /// Applies the remembered pitch-correction choice to the engine.
  Future<void> restorePitchCorrection() async {
    final String? saved =
        await ref.read(settingsRepositoryProvider).readRaw('pitch_correction');
    final bool enabled = saved != 'false';
    await _api.setPitchCorrection(enabled);
    state = state.copyWith(pitchCorrection: enabled);
  }

  /// A subtitle file next to the video with the same base name loads itself.
  /// Nothing happens when the folder was never granted; the manual picker in
  /// the subtitles sheet stays the fallback.
  Future<void> _autoLoadSidecar(Video video) async {
    try {
      final String? uri =
          await ref.read(storageApiProvider).findSidecarSubtitle(video.uri);
      if (uri == null || uri.isEmpty) return;
      await _api.loadExternalSubtitle(uri, 'und');
      unawaited(_refreshTracks());
    } on Object {
      // A missing sidecar is not an error the viewer needs to see.
    }
  }

  /// Pauses without toggling. Used when the app leaves the foreground with
  /// audio only switched off.
  Future<void> pause() async {
    if (!state.isPlaying) return;
    await _api.pause();
    state = state.copyWith(isPlaying: false);
    _stopPolling();
    await _persistPosition();
  }

  Future<void> togglePlayPause() async {
    if (state.isPlaying) {
      await _api.pause();
      state = state.copyWith(isPlaying: false);
      _stopPolling();
      await _persistPosition();
    } else {
      await _api.play();
      state = state.copyWith(isPlaying: true);
      _startPolling();
    }
    _armHideTimer();
  }

  Future<void> seekTo(Duration position) async {
    final Duration clamped = Duration(
      milliseconds: position.inMilliseconds.clamp(
        0,
        state.duration.inMilliseconds,
      ),
    );
    await _api.seekTo(clamped.inMilliseconds);
    state = state.copyWith(position: clamped);
  }

  Future<void> seekBy(Duration delta) =>
      seekTo(state.position + delta);

  Future<void> setSpeed(double speed) async {
    await _api.setSpeed(speed);
    state = state.copyWith(speed: speed);
  }

  Future<void> setVolume(double volume) async {
    await _api.setVolume(volume.clamp(0.0, 1.0));
    state = state.copyWith(volume: volume.clamp(0.0, 1.0));
  }

  /// Night mode: a further dim of the window below the system brightness, 0-1.
  /// 0 is off. It multiplies the window brightness, so the picture itself is
  /// never covered by a dark layer; the screen simply emits less light.
  double get nightLevel => _nightLevel;
  double _nightLevel = 0;

  Future<void> setNightLevel(double level) async {
    _nightLevel = level.clamp(0.0, 1.0);
    await _applyWindowBrightness();
    await ref
        .read(settingsRepositoryProvider)
        .writeRaw('night_level', _nightLevel.toStringAsFixed(2));
  }

  Future<void> _applyWindowBrightness() async {
    final double base = state.brightness <= 0 ? 1.0 : state.brightness;
    final double effective =
        (base * (1 - 0.65 * _nightLevel)).clamp(0.01, 1.0);
    await _api.setScreenBrightness(effective);
  }

  Future<void> restoreNightLevel() async {
    final String? saved =
        await ref.read(settingsRepositoryProvider).readRaw('night_level');
    _nightLevel = (double.tryParse(saved ?? '0') ?? 0).clamp(0.0, 1.0);
    state = state.copyWith(nightLevel: _nightLevel);
    await _applyWindowBrightness();
  }

  Future<void> setBrightness(double brightness) async {
    final double value = brightness.clamp(0.01, 1.0);
    state = state.copyWith(brightness: value);
    await _applyWindowBrightness();
  }

  Future<void> setRepeatMode(String mode) async {
    await _api.setRepeatMode(mode);
    state = state.copyWith(repeatMode: mode);
  }

  Future<void> setAbLoop(int? startMs, int? endMs) async {
    await _api.setAbLoop(startMs, endMs);
    if (startMs == null || endMs == null) {
      state = state.copyWith(clearAbLoop: true);
    } else {
      state = state.copyWith(
        abLoopStartMs: startMs,
        abLoopEndMs: endMs,
      );
    }
  }

  Future<void> selectTrack(String trackId) async {
    await _api.selectTrack(trackId);
    await _refreshTracks();
  }

  Future<void> loadExternalSubtitle(String uri, String language) async {
    try {
      await _api.loadExternalSubtitle(uri, language);
      await _refreshTracks();
    } on Object catch (e) {
      state = state.copyWith(error: _mapError(e));
    }
  }

  Future<void> next() async {
    if (!state.hasNext) return;
    final int nextIndex = state.queueIndex + 1;
    await _loadIndex(nextIndex);
  }

  Future<void> previous() async {
    // If more than 5s in, restart the current video (standard behaviour).
    if (state.position.inSeconds > 5) {
      await seekTo(Duration.zero);
      return;
    }
    if (!state.hasPrevious) return;
    await _loadIndex(state.queueIndex - 1);
  }

  /// Moves to another entry of the current queue.
  ///
  /// The queue itself is passed back unchanged: it is the folder, and its order
  /// does not depend on where the viewer is in it. The index moves here, before
  /// the load starts, so a second tap during an in-flight load reads the right
  /// place instead of the one before it.
  Future<void> _loadIndex(int index) async {
    final List<Video> queue = state.queue;
    if (index < 0 || index >= queue.length) return;
    final Video video = queue[index];
    await _persistPosition();
    state = state.copyWith(queueIndex: index);
    await load(video, queue: queue, resume: true);
  }

  Future<void> toggleLock() async {
    state = state.copyWith(isLocked: !state.isLocked);
  }

  void showControls() {
    state = state.copyWith(controlsVisible: true);
    _armHideTimer();
  }

  void hideControls() {
    _hideTimer?.cancel();
    state = state.copyWith(controlsVisible: false);
  }

  void setLandscape(bool landscape) {
    state = state.copyWith(isLandscape: landscape);
  }

  void setPip(bool pip) {
    state = state.copyWith(isPip: pip);
    if (pip) {
      _stopPolling();
    } else if (state.isPlaying) {
      _startPolling();
    }
  }

  /// How long the volume takes to reach zero before the sleep timer pauses.
  static const Duration fadeDuration = Duration(seconds: 20);

  /// Starts a sleep timer: a fixed duration, or the end of this video.
  ///
  /// The volume fades out over the last [fadeDuration] so playback stops
  /// gently instead of cutting off mid-sentence.
  void startSleepTimer(Duration? duration, {bool endOfVideo = false}) {
    _cancelSleepInternals();
    if (endOfVideo) {
      state = state.copyWith(
        sleepEndOfVideo: true,
        clearSleepEndsAt: true,
      );
      return;
    }
    if (duration == null) {
      cancelSleepTimer();
      return;
    }
    _sleepEndsAt = DateTime.now().add(duration);
    state = state.copyWith(
      sleepEndsAt: _sleepEndsAt,
      sleepEndOfVideo: false,
    );
    final Duration fadeStart = duration - fadeDuration;
    if (fadeStart > Duration.zero) {
      _sleepTimer = Timer(fadeStart, _startFade);
    } else {
      _startFade();
    }
  }

  void _startFade() {
    _fadeTimer?.cancel();
    final double startVolume = state.volume <= 0 ? 1.0 : state.volume;
    const int steps = 40;
    const Duration step = Duration(milliseconds: 500);
    int taken = 0;
    _fadeTimer = Timer.periodic(step, (Timer timer) async {
      taken++;
      final double next =
          (startVolume * (1 - taken / steps)).clamp(0.0, 1.0);
      if (next > 0.02) {
        await setVolume(next);
        return;
      }
      timer.cancel();
      await _finishSleep();
    });
  }

  Future<void> _finishSleep() async {
    _cancelSleepInternals();
    await _api.pause();
    state = state.copyWith(isPlaying: false, clearSleepEndsAt: true);
    _stopPolling();
    await _persistPosition();
    if (state.volume < 1.0) {
      await setVolume(1.0);
    }
  }

  void _cancelSleepInternals() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _fadeTimer?.cancel();
    _fadeTimer = null;
  }

  void cancelSleepTimer() {
    _cancelSleepInternals();
    _sleepEndsAt = null;
    state = state.copyWith(clearSleepEndsAt: true);
    if (state.volume < 1.0) {
      unawaited(setVolume(1.0));
    }
  }

  DateTime? get sleepEndsAt => _sleepEndsAt;

  /// Called on every position update: "end of video" sleeps fade near the end.
  void checkSleepEndOfVideo() {
    if (!state.sleepEndOfVideo) return;
    final int duration = state.duration.inMilliseconds;
    if (duration <= 0) return;
    final int remaining = duration - state.position.inMilliseconds;
    if (remaining <= fadeDuration.inMilliseconds && _fadeTimer == null) {
      _startFade();
    }
  }

  // ---------------------------------------------------------------------
  // Subtitles: delay per track and a second, independent track.
  // ---------------------------------------------------------------------

  /// Appends cues decoded by Media3 for the embedded subtitle track.
  void appendNativeCues(List<CueMessage> incoming) {
    if (incoming.isEmpty) return;
    final List<SubtitleCue> merged = <SubtitleCue>[..._nativeCues];
    final Set<String> seen = merged
        .map((SubtitleCue c) => '${c.startMs}|${c.text}')
        .toSet();
    for (final CueMessage cue in incoming) {
      final String key = '${cue.startMs}|${cue.text}';
      if (seen.add(key)) {
        merged.add(SubtitleCue(
          startMs: cue.startMs,
          endMs: cue.endMs,
          text: cue.text,
        ));
      }
    }
    merged.sort(
      (SubtitleCue a, SubtitleCue b) => a.startMs.compareTo(b.startMs),
    );
    _nativeCues = merged.length > 4000
        ? merged.sublist(merged.length - 4000)
        : merged;
    state = state.copyWith(primaryCues: _nativeCues);
    unawaited(_syncSubtitleRenderer());
  }

  Future<void> setPrimaryDelay(int delayMs) async {
    state = state.copyWith(primaryDelayMs: delayMs);
    await _syncSubtitleRenderer();
    await _persistPerFile('sub_delay1', '$delayMs');
  }

  Future<void> setSecondaryDelay(int delayMs) async {
    state = state.copyWith(secondaryDelayMs: delayMs);
    await _syncSubtitleRenderer();
    await _persistPerFile('sub_delay2', '$delayMs');
  }

  /// Picks a second subtitle file and shows it above the current one.
  Future<void> pickSecondSubtitle() async {
    final StorageApi storage = ref.read(storageApiProvider);
    final DocumentInfoMessage? doc = await storage.pickSubtitleFile();
    if (doc == null) return;
    final String raw = await storage.readTextFile(doc.uri, 4 * 1024 * 1024);
    final List<SubtitleCue> cues = parseSubtitles(raw);
    if (cues.isEmpty) {
      throw const PlaybackFailure(PlaybackFailureKind.unknown);
    }
    _secondCues = cues;
    state = state.copyWith(
      secondaryCues: _secondCues,
      secondSubtitleName: doc.name,
    );
    await _syncSubtitleRenderer();
    await _persistPerFile('sub2_uri', doc.uri);
    await _persistPerFile('sub2_name', doc.name);
  }

  Future<void> clearSecondSubtitle() async {
    _secondCues = <SubtitleCue>[];
    state = state.copyWith(
      secondaryCues: _secondCues,
      clearSecondSubtitle: true,
      secondaryDelayMs: 0,
    );
    await _syncSubtitleRenderer();
    await _persistPerFile('sub2_uri', '');
    await _persistPerFile('sub2_name', '');
    await _persistPerFile('sub_delay2', '0');
  }

  /// Hides Media3's subtitle layer while Frame draws its own.
  Future<void> _syncSubtitleRenderer() async {
    await _api.setNativeSubtitleVisible(!state.ownSubtitleRenderer);
  }

  // ---------------------------------------------------------------------
  // A-B repeat
  // ---------------------------------------------------------------------

  Future<void> markA() async {
    state = state.copyWith(abPendingStartMs: state.position.inMilliseconds);
  }

  Future<void> markB() async {
    final int? start = state.abPendingStartMs ?? state.abLoopStartMs;
    final int end = state.position.inMilliseconds;
    if (start == null || end <= start + 300) return;
    await setAbLoop(start, end);
  }

  Future<void> clearAbLoop() async {
    await setAbLoop(null, null);
  }

  /// One-tap control: set A, then B, then clear.
  Future<void> cycleAbLoop() async {
    if (state.hasAbLoop) {
      await clearAbLoop();
      return;
    }
    if (state.hasPendingA) {
      await markB();
      return;
    }
    await markA();
  }

  // ---------------------------------------------------------------------
  // Aspect ratio and zoom (remembered per file)
  // ---------------------------------------------------------------------

  static const List<String> aspectModes = <String>[
    'fit',
    'fill',
    'crop',
    'stretch',
  ];

  Future<void> cycleAspect() async {
    final int index = aspectModes.indexOf(state.aspectMode);
    final String next = aspectModes[(index + 1) % aspectModes.length];
    await setAspectMode(next);
  }

  Future<void> setAspectMode(String mode) async {
    await _api.setAspectMode(mode);
    state = state.copyWith(aspectMode: mode);
    await _persistPerFile('aspect', mode);
  }

  Future<void> setZoom(double zoom) async {
    state = state.copyWith(zoom: zoom.clamp(1.0, 4.0));
  }

  Future<void> saveZoom() async {
    await _persistPerFile('zoom', state.zoom.toStringAsFixed(2));
  }

  Future<void> resetZoom() async {
    state = state.copyWith(zoom: 1.0);
    await _persistPerFile('zoom', '1.00');
  }

  // ---------------------------------------------------------------------
  // Per-file preferences
  // ---------------------------------------------------------------------

  Future<void> _persistPerFile(String prefix, String value) async {
    final Video? video = state.video;
    if (video == null) return;
    final SettingsRepository settings = ref.read(settingsRepositoryProvider);
    await settings.writeRaw('${prefix}_${video.id}', value);
  }

  Future<void> _restorePerFilePrefs(Video video) async {
    final SettingsRepository settings = ref.read(settingsRepositoryProvider);
    final String? aspect = await settings.readRaw('aspect_${video.id}');
    final String? zoom = await settings.readRaw('zoom_${video.id}');
    final String? delay1 = await settings.readRaw('sub_delay1_${video.id}');
    final String? delay2 = await settings.readRaw('sub_delay2_${video.id}');
    final String? sub2Uri = await settings.readRaw('sub2_uri_${video.id}');
    final String? sub2Name = await settings.readRaw('sub2_name_${video.id}');
    final String mode =
        aspect != null && aspectModes.contains(aspect) ? aspect : 'fit';
    await _api.setAspectMode(mode);
    _secondCues = <SubtitleCue>[];
    if (sub2Uri != null && sub2Uri.isNotEmpty) {
      try {
        final StorageApi storage = ref.read(storageApiProvider);
        final String raw =
            await storage.readTextFile(sub2Uri, 4 * 1024 * 1024);
        _secondCues = parseSubtitles(raw);
      } on Object {
        _secondCues = <SubtitleCue>[];
      }
    }
    state = state.copyWith(
      aspectMode: mode,
      zoom: (double.tryParse(zoom ?? '1') ?? 1).clamp(1.0, 4.0),
      primaryDelayMs: int.tryParse(delay1 ?? '0') ?? 0,
      secondaryDelayMs: int.tryParse(delay2 ?? '0') ?? 0,
      secondaryCues: _secondCues,
      secondSubtitleName: _secondCues.isEmpty ? null : sub2Name,
      clearSecondSubtitle: _secondCues.isEmpty,
    );
    await _syncSubtitleRenderer();
  }

  /// Called by the UI when the native side pushes a state snapshot.
  void applyNativeState(PlayerStateMessage message) {
    state = state.copyWith(
      isPlaying: message.isPlaying,
      position: Duration(milliseconds: message.positionMs),
      duration: Duration(milliseconds: message.durationMs),
      buffered: Duration(milliseconds: message.bufferedMs),
      speed: message.speed,
      volume: message.volume,
      repeatMode: message.repeatMode,
      isBuffering: message.isBuffering,
      error: message.errorCode != null
          ? PlaybackFailure(
              _kindFromCode(message.errorCode!),
              detail: message.errorMessage,
            )
          : null,
      clearError: message.errorCode == null,
    );
  }

  /// Called when the native side reports the frame's luminance bands.
  void applyLuminance(double top, double center, double bottom) {
    // A small deadband: repainting the palette on every sample would flicker
    // between two nearly identical colours.
    if ((state.topLuminance - top).abs() < 0.03 &&
        (state.centerLuminance - center).abs() < 0.03 &&
        (state.bottomLuminance - bottom).abs() < 0.03) {
      return;
    }
    state = state.copyWith(
      topLuminance: top,
      centerLuminance: center,
      bottomLuminance: bottom,
    );
  }

  /// Called by the UI when the native side pushes a track list.
  void applyTracks(List<TrackMessage> tracks) {
    state = state.copyWith(
      audioTracks: tracks
          .where((TrackMessage t) => t.kind == 'audio')
          .map(_trackFromMessage)
          .toList(),
      subtitleTracks: tracks
          .where((TrackMessage t) => t.kind == 'subtitle')
          .map(_trackFromMessage)
          .toList(),
    );
  }

  /// Called by the UI when the native side pushes an error.
  void applyError(PlayerErrorMessage error) {
    state = state.copyWith(
      error: PlaybackFailure(
        _kindFromCode(error.code),
        detail: error.message,
      ),
    );
  }

  /// Persists resume position + history. Called on pause, on video
  /// switch and when the player page is disposed.
  Future<void> disposePlayer() async {
    await _persistPosition();
    _pollTimer?.cancel();
    _hideTimer?.cancel();
    _sleepTimer?.cancel();
    await _api.release();
  }

  Future<void> _persistPosition() async {
    final Video? video = state.video;
    if (video == null) return;
    final int positionMs = state.position.inMilliseconds;
    await _videos.saveResumePosition(video.id, positionMs);
    await _videos.recordPlay(video.id, positionMs);
  }

  Future<void> _refreshTracks() async {
    final List<TrackMessage> tracks = await _api.getTracks();
    applyTracks(tracks);
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_positionPollInterval, (_) async {
      try {
        final PlayerStateMessage snapshot = await _api.getState();
        applyNativeState(snapshot);
        checkSleepEndOfVideo();
      } on Object {
        // Poll failures are transient; the next tick retries.
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _armHideTimer() {
    _hideTimer?.cancel();
    // Never auto-hide while locked, paused, buffering or mid-scrub: the user is
    // either not watching or actively using the controls.
    if (state.isLocked || !state.isPlaying || state.isScrubbing) return;
    _hideTimer = Timer(_controlsAutoHide, () {
      if (state.isPlaying && !state.isScrubbing && !state.isLocked) {
        state = state.copyWith(controlsVisible: false);
      }
    });
  }

  /// Marks a drag on the seek bar or a slider so the auto-hide timer stands down.
  void setScrubbing(bool scrubbing) {
    if (state.isScrubbing == scrubbing) return;
    state = state.copyWith(isScrubbing: scrubbing);
    if (!scrubbing) showControls();
  }

  PlaybackFailureKind _kindFromCode(String code) {
    return switch (code) {
      'unsupported_codec' => PlaybackFailureKind.unsupportedCodec,
      'corrupt_file' => PlaybackFailureKind.corruptFile,
      'decoder_init_failed' => PlaybackFailureKind.decoderInitFailed,
      'hardware_decoder_failed' =>
        PlaybackFailureKind.hardwareDecoderFailed,
      'audio_output_changed' => PlaybackFailureKind.audioOutputChanged,
      _ => PlaybackFailureKind.unknown,
    };
  }

  MediaTrack _trackFromMessage(TrackMessage message) {
    return MediaTrack(
      id: message.id,
      kind: message.kind,
      label: message.label,
      language: message.language,
      isSelected: message.isSelected,
      isExternal: message.isExternal,
    );
  }

  Failure _mapError(Object error) {
    if (error is Failure) return error;
    return const PlaybackFailure(PlaybackFailureKind.unknown);
  }
}
