/// Immutable UI state for the video player (presentation layer).
///
/// The native ExoPlayer is the source of truth; this state is a
/// snapshot of it plus UI-only fields (controls visibility, lock,
/// orientation). It is rebuilt from typed [PlayerStateMessage] events
/// and from user actions — never the other way around.
library;

import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/failures.dart';
import 'package:frame/core/player/subtitle_cues.dart';

class PlayerUiState {
  const PlayerUiState({
    this.video,
    this.queue = const <Video>[],
    this.queueIndex = 0,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffered = Duration.zero,
    this.speed = 1.0,
    this.volume = 1.0,
    this.brightness = 1.0,
    this.repeatMode = 'off',
    this.isBuffering = false,
    this.isLocked = false,
    this.isScrubbing = false,
    this.controlsVisible = true,
    this.isPip = false,
    this.isLandscape = true,
    this.audioTracks = const <MediaTrack>[],
    this.subtitleTracks = const <MediaTrack>[],
    this.abLoopStartMs,
    this.abLoopEndMs,
    this.abPendingStartMs,
    this.primaryCues = const <SubtitleCue>[],
    this.secondaryCues = const <SubtitleCue>[],
    this.primaryDelayMs = 0,
    this.secondaryDelayMs = 0,
    this.secondSubtitleName,
    this.aspectMode = 'fit',
    this.zoom = 1.0,
    this.nightLevel = 0,
    this.pitchCorrection = true,
    this.audioOnly = false,
    this.topLuminance = 0,
    this.centerLuminance = 0,
    this.bottomLuminance = 0,
    this.sleepEndsAt,
    this.sleepEndOfVideo = false,
    this.error,
    this.isLoading = false,
  });

  final Video? video;
  final List<Video> queue;
  final int queueIndex;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Duration buffered;
  final double speed;
  final double volume;

  /// Screen brightness 0.01 - 1.0.
  final double brightness;

  /// off | one | all
  final String repeatMode;
  final bool isBuffering;

  /// When locked, only the unlock control responds.
  final bool isLocked;

  /// True while the user drags the seek bar or a slider: the controls must not
  /// auto-hide under their finger.
  final bool isScrubbing;
  final bool controlsVisible;
  final bool isPip;
  final bool isLandscape;
  final List<MediaTrack> audioTracks;
  final List<MediaTrack> subtitleTracks;
  final int? abLoopStartMs;
  final int? abLoopEndMs;

  /// Set while the user has marked A and is waiting to mark B.
  final int? abPendingStartMs;

  /// Cues decoded by Media3 (embedded subtitle track).
  final List<SubtitleCue> primaryCues;

  /// Cues of a second, external subtitle file shown above the first.
  final List<SubtitleCue> secondaryCues;

  /// Per-file subtitle delays, in milliseconds.
  final int primaryDelayMs;
  final int secondaryDelayMs;
  final String? secondSubtitleName;

  /// fit | fill | crop | stretch
  final String aspectMode;

  /// Pinch-to-zoom factor applied on top of [aspectMode].
  final double zoom;

  /// Average luminance of the top, centre and bottom thirds of the frame on
  /// screen, sampled natively on a throttle. Drives the control palette.
  final double topLuminance;

  /// Night mode level, 0 (off) to 1 (deepest dim).
  final double nightLevel;

  /// Speed changes keep the natural pitch (Media3 time-stretch).
  final bool pitchCorrection;

  /// The video track is disabled; playback runs with the screen off.
  final bool audioOnly;
  final double centerLuminance;
  final double bottomLuminance;

  /// Sleep timer: a wall-clock deadline, or "when this video ends".
  final DateTime? sleepEndsAt;
  final bool sleepEndOfVideo;
  final Failure? error;
  final bool isLoading;

  bool get hasNext => queueIndex < queue.length - 1;
  bool get hasPrevious => queueIndex > 0;
  bool get hasAbLoop => abLoopStartMs != null && abLoopEndMs != null;
  bool get hasPendingA => abPendingStartMs != null;
  bool get hasSleepTimer => sleepEndsAt != null || sleepEndOfVideo;

  /// True when Frame must draw subtitles itself (delay or second track).
  bool get ownSubtitleRenderer =>
      primaryDelayMs != 0 ||
      secondaryCues.isNotEmpty ||
      secondaryDelayMs != 0;

  List<SubtitleCue> visiblePrimaryCues() =>
      activeCues(primaryCues, position.inMilliseconds, primaryDelayMs);

  List<SubtitleCue> visibleSecondaryCues() =>
      activeCues(secondaryCues, position.inMilliseconds, secondaryDelayMs);

  double get progressFraction {
    if (duration.inMilliseconds <= 0) return 0;
    return (position.inMilliseconds / duration.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  PlayerUiState copyWith({
    Video? video,
    List<Video>? queue,
    int? queueIndex,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    Duration? buffered,
    double? speed,
    double? volume,
    double? brightness,
    String? repeatMode,
    bool? isBuffering,
    bool? isLocked,
    bool? isScrubbing,
    bool? controlsVisible,
    bool? isPip,
    bool? isLandscape,
    List<MediaTrack>? audioTracks,
    List<MediaTrack>? subtitleTracks,
    int? abLoopStartMs,
    int? abLoopEndMs,
    int? abPendingStartMs,
    List<SubtitleCue>? primaryCues,
    List<SubtitleCue>? secondaryCues,
    int? primaryDelayMs,
    int? secondaryDelayMs,
    String? secondSubtitleName,
    String? aspectMode,
    double? zoom,
    double? nightLevel,
    bool? pitchCorrection,
    bool? audioOnly,
    double? topLuminance,
    double? centerLuminance,
    double? bottomLuminance,
    DateTime? sleepEndsAt,
    bool? sleepEndOfVideo,
    Failure? error,
    bool? isLoading,
    bool clearError = false,
    bool clearAbLoop = false,
    bool clearAbPending = false,
    bool clearSecondSubtitle = false,
    bool clearSleepEndsAt = false,
  }) {
    return PlayerUiState(
      video: video ?? this.video,
      queue: queue ?? this.queue,
      queueIndex: queueIndex ?? this.queueIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      buffered: buffered ?? this.buffered,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      brightness: brightness ?? this.brightness,
      repeatMode: repeatMode ?? this.repeatMode,
      isBuffering: isBuffering ?? this.isBuffering,
      isLocked: isLocked ?? this.isLocked,
      isScrubbing: isScrubbing ?? this.isScrubbing,
      controlsVisible: controlsVisible ?? this.controlsVisible,
      isPip: isPip ?? this.isPip,
      isLandscape: isLandscape ?? this.isLandscape,
      audioTracks: audioTracks ?? this.audioTracks,
      subtitleTracks: subtitleTracks ?? this.subtitleTracks,
      abLoopStartMs: clearAbLoop ? null : (abLoopStartMs ?? this.abLoopStartMs),
      abLoopEndMs: clearAbLoop ? null : (abLoopEndMs ?? this.abLoopEndMs),
      abPendingStartMs: clearAbLoop || clearAbPending
          ? null
          : (abPendingStartMs ?? this.abPendingStartMs),
      primaryCues: primaryCues ?? this.primaryCues,
      secondaryCues: secondaryCues ?? this.secondaryCues,
      primaryDelayMs: primaryDelayMs ?? this.primaryDelayMs,
      secondaryDelayMs: secondaryDelayMs ?? this.secondaryDelayMs,
      secondSubtitleName: clearSecondSubtitle
          ? null
          : (secondSubtitleName ?? this.secondSubtitleName),
      aspectMode: aspectMode ?? this.aspectMode,
      zoom: zoom ?? this.zoom,
      nightLevel: nightLevel ?? this.nightLevel,
      pitchCorrection: pitchCorrection ?? this.pitchCorrection,
      audioOnly: audioOnly ?? this.audioOnly,
      topLuminance: topLuminance ?? this.topLuminance,
      centerLuminance: centerLuminance ?? this.centerLuminance,
      bottomLuminance: bottomLuminance ?? this.bottomLuminance,
      sleepEndsAt:
          clearSleepEndsAt ? null : (sleepEndsAt ?? this.sleepEndsAt),
      sleepEndOfVideo: sleepEndOfVideo ?? this.sleepEndOfVideo,
      error: clearError ? null : (error ?? this.error),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
