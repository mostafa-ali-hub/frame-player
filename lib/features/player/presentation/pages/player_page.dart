/// The player screen.
///
/// Composition only: the video surface, the gesture layer, and the control
/// surfaces built from the player tokens. All playback state lives in
/// [PlayerController]; every value drawn here comes from
/// `lib/core/design/player_tokens.dart`.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/design/player_tokens.dart';
import 'package:frame/core/di/app_providers.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/player/player_controller.dart';
import 'package:frame/core/player/player_events.dart';
import 'package:frame/core/player/player_state.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/utils/format.dart';
import 'package:frame/core/widgets/widgets.dart';
import 'package:frame/features/player/presentation/widgets/player_bottom_actions.dart';
import 'package:frame/features/player/presentation/widgets/player_gesture_readout.dart';
import 'package:frame/features/player/presentation/widgets/player_seek_bar.dart';
import 'package:frame/features/player/presentation/widgets/player_sheets.dart';
import 'package:frame/features/player/presentation/widgets/player_top_bar.dart';
import 'package:frame/features/player/presentation/widgets/player_transport.dart';
import 'package:frame/features/player/presentation/widgets/player_view.dart';
import 'package:frame/features/player/presentation/widgets/subtitle_layer.dart';
import 'package:frame/l10n/app_localizations.dart';

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({required this.args, super.key});

  final PlayerArgs args;

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage>
    with WidgetsBindingObserver {
  Video? _video;
  bool _loading = true;
  bool _orientationApplied = false;
  bool _sheetOpen = false;

  /// The readout for the gesture in progress (mpv's single best idea).
  String? _readoutPrimary;
  String? _readoutSecondary;
  Timer? _readoutTimer;

  Duration? _dragSeekPreview;
  double? _dragStartPositionMs;

  // Scrub preview (a real frame from the file, not a guess).
  String? _previewPath;
  int? _previewTimeMs;
  Timer? _previewDebounce;

  // Long-press 2x.
  bool _boostActive = false;
  double _speedBeforeBoost = 1;

  // Double-tap side indicator.
  bool? _sideIndicatorLeft;
  Timer? _sideIndicatorTimer;

  PlayerUiState get _state => ref.watch(playerControllerProvider);

  // Which glyph state each band is currently in, for the hysteresis.
  bool _inkTop = false;
  bool _inkCenter = false;
  bool _inkBottom = false;

  late final PlayerController _ctrl;

  PlayerController _controller() => _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(playerControllerProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    PlayerEventDispatcher.onStateChanged = (PlayerStateMessage message) {
      _ctrl.applyNativeState(message);
    };
    PlayerEventDispatcher.onError = (PlayerErrorMessage error) {
      _ctrl.applyError(error);
    };
    PlayerEventDispatcher.onTracksChanged = (List<TrackMessage> tracks) {
      _ctrl.applyTracks(tracks);
    };
    PlayerEventDispatcher.onPipChanged = (bool inPip) {
      _ctrl.setPip(inPip);
    };
    PlayerEventDispatcher.onCues = (List<CueMessage> cues) {
      _ctrl.appendNativeCues(cues);
    };
    PlayerEventDispatcher.onLuminance =
        (double top, double center, double bottom) {
      _ctrl.applyLuminance(top, center, bottom);
    };
    unawaited(_loadAndPlay());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_orientationApplied) return;
    _orientationApplied = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ctrl.setLandscape(
        MediaQuery.orientationOf(context) == Orientation.landscape,
      );
    });
  }

  @override
  void dispose() {
    PlayerEventDispatcher.onStateChanged = null;
    PlayerEventDispatcher.onError = null;
    PlayerEventDispatcher.onTracksChanged = null;
    PlayerEventDispatcher.onPipChanged = null;
    PlayerEventDispatcher.onCues = null;
    PlayerEventDispatcher.onLuminance = null;
    _readoutTimer?.cancel();
    _previewDebounce?.cancel();
    _sideIndicatorTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_ctrl.disposePlayer());
    unawaited(SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool background =
        state == AppLifecycleState.paused || state == AppLifecycleState.hidden;
    if (!background) return;
    _ctrl.hideControls();
    // Audio only is off by default: locking the screen or leaving the app stops
    // the sound unless the viewer turned it on. Picture-in-picture is not
    // leaving: the video is still on screen, so it keeps playing.
    final PlayerUiState current = ref.read(playerControllerProvider);
    if (!current.audioOnly && !current.isPip && current.isPlaying) {
      unawaited(_ctrl.pause());
    }
  }

  Future<void> _loadAndPlay() async {
    try {
      final Video? video =
          await ref.read(videoRepositoryProvider).byId(widget.args.videoId);
      if (video == null) {
        setState(() => _loading = false);
        return;
      }
      List<Video> queue = <Video>[];
      if (widget.args.queueVideoIds.isNotEmpty) {
        final List<Video> all = await ref.read(videoRepositoryProvider).all();
        queue = <Video>[
          for (final String id in widget.args.queueVideoIds)
            ...all.where((Video v) => v.id == id),
        ];
      }
      if (!mounted) return;
      setState(() {
        _video = video;
        _loading = false;
      });
      await _ctrl.load(video, queue: queue);
      await _ctrl.restoreNightLevel();
      await _ctrl.restorePitchCorrection();
      await _ctrl.restoreAudioOnly();
    } on Object {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------------------------------------------------------------------
  // Gestures
  // ---------------------------------------------------------------------

  void _toggleControls() {
    if (_state.controlsVisible) {
      _ctrl.hideControls();
    } else {
      _ctrl.showControls();
    }
  }

  void _showReadout(String primary, String? secondary) {
    _readoutTimer?.cancel();
    _previewDebounce?.cancel();
    _sideIndicatorTimer?.cancel();
    setState(() {
      _readoutPrimary = primary;
      _readoutSecondary = secondary;
    });
    _readoutTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _readoutPrimary = null;
        _readoutSecondary = null;
      });
    });
  }

  String _timecode(Duration d) {
    final int hours = d.inHours;
    final String mm = (d.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  /// Asks for a thumbnail of the frame the user is about to land on. Debounced
  /// so a fast drag does not queue a decode per pixel.
  void _requestPreview(Duration target) {
    final Video? video = _video;
    if (video == null) return;
    _previewDebounce?.cancel();
    _previewDebounce = Timer(const Duration(milliseconds: 120), () async {
      try {
        final String? path = await ref
            .read(thumbnailServiceProvider)
            .thumbnailFor(
              video.uri,
              timeMs: target.inMilliseconds,
              maxWidth: 240,
            );
        if (!mounted || path == null) return;
        setState(() {
          _previewPath = path;
          _previewTimeMs = target.inMilliseconds;
        });
      } on Object {
        // A preview that cannot be decoded is not an error worth showing.
      }
    });
  }

  void _onSeekDragStart() {
    _dragStartPositionMs = _state.position.inMilliseconds.toDouble();
    _controller().setScrubbing(true);
  }

  void _onSeekDrag(double dx, double width) {
    final PlayerUiState state = _state;
    if (state.duration.inMilliseconds <= 0) return;
    final double base = _dragStartPositionMs ??
        state.position.inMilliseconds.toDouble();
    final double deltaMs =
        (dx / width) * state.duration.inMilliseconds * 0.5;
    final double targetMs = (base + deltaMs).clamp(
      0,
      state.duration.inMilliseconds.toDouble(),
    );
    final Duration target = Duration(milliseconds: targetMs.round());
    setState(() => _dragSeekPreview = target);
    _requestPreview(target);
    final Duration delta = target - Duration(milliseconds: base.round());
    final String sign = delta.isNegative ? '-' : '+';
    final Duration abs = delta.abs();
    _showReadout(
      '$sign${abs.inMinutes.toString().padLeft(2, '0')}:'
          '${(abs.inSeconds % 60).toString().padLeft(2, '0')}',
      '${_timecode(target)} / ${_timecode(state.duration)}',
    );
  }

  void _onSeekDragEnd() {
    _controller().setScrubbing(false);
    final Duration? preview = _dragSeekPreview;
    if (preview != null) {
      unawaited(_controller().seekTo(preview));
    }
    _previewDebounce?.cancel();
    setState(() {
      _dragSeekPreview = null;
      _dragStartPositionMs = null;
      _previewPath = null;
      _previewTimeMs = null;
    });
  }

  void _onBrightnessDrag(PlayerUiState state, double dy) {
    final double next = (state.brightness - dy / 200).clamp(0.01, 1.0);
    unawaited(_controller().setBrightness(next));
    _showReadout('${(next * 100).round()}%', null);
  }

  void _onVolumeDrag(PlayerUiState state, double dy) {
    final double next = (state.volume - dy / 200).clamp(0.0, 1.0);
    unawaited(_controller().setVolume(next));
    _showReadout('${(next * 100).round()}%', null);
  }

  void _onDoubleTapSeek(bool forward) {
    final Duration delta = Duration(seconds: forward ? 10 : -10);
    unawaited(_controller().seekBy(delta));
    _showReadout(
      '${forward ? '+' : '-'}10s',
      _timecode(_state.position + delta),
    );
    // A short indicator on the side that was tapped, as well as the readout.
    _sideIndicatorTimer?.cancel();
    setState(() => _sideIndicatorLeft = !forward);
    _sideIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _sideIndicatorLeft = null);
    });
  }

  void _startBoost() {
    if (_boostActive) return;
    _speedBeforeBoost = _state.speed;
    _boostActive = true;
    unawaited(_controller().setSpeed(2.0));
    setState(() {});
  }

  void _endBoost() {
    if (!_boostActive) return;
    _boostActive = false;
    unawaited(_controller().setSpeed(_speedBeforeBoost));
    setState(() {});
  }

  bool _fullscreen = false;

  Future<void> _toggleOrientation() async {
    final bool landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    await SystemChrome.setPreferredOrientations(
      landscape
          ? <DeviceOrientation>[DeviceOrientation.portraitUp]
          : <DeviceOrientation>[
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ],
    );
    if (!mounted) return;
    _controller().setLandscape(!landscape);
  }

  /// Hides the system bars; a second press brings them back.
  void _toggleFullscreen() {
    _fullscreen = !_fullscreen;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        _fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Sheets
  // ---------------------------------------------------------------------

  Future<void> _openSheet(WidgetBuilder builder) async {
    _ctrl.hideControls();
    setState(() => _sheetOpen = true);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: PlayerColors.scrim,
      isScrollControlled: true,
      builder: builder,
    );
    if (!mounted) return;
    setState(() => _sheetOpen = false);
    _ctrl.showControls();
  }

  Future<void> _openSettingsSheet() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PlayerUiState state = _state;
    return _openSheet(
      (BuildContext context) => PlayerSettingsSheet(
        speed: state.speed,
        onSpeed: (double s) => unawaited(_controller().setSpeed(s)),
        pitchCorrection: state.pitchCorrection,
        onPitchCorrection: (bool v) =>
            unawaited(_controller().setPitchCorrection(v)),
        subtitleTracks: state.subtitleTracks,
        onSelectTrack: (String id) =>
            unawaited(_controller().selectTrack(id)),
        onSubtitleOff: () =>
            unawaited(_controller().selectTrack('subtitle_off')),
        onLoadExternalSubtitle: () => unawaited(_loadExternalSubtitle()),
        primaryDelayMs: state.primaryDelayMs,
        onPrimaryDelay: (int ms) =>
            unawaited(_controller().setPrimaryDelay(ms)),
        secondSubtitleName: state.secondSubtitleName,
        secondaryDelayMs: state.secondaryDelayMs,
        onAddSecondSubtitle: () => unawaited(_addSecondSubtitle()),
        onClearSecondSubtitle: () =>
            unawaited(_controller().clearSecondSubtitle()),
        onSecondaryDelay: (int ms) =>
            unawaited(_controller().setSecondaryDelay(ms)),
        landscape: _state.isLandscape,
      ),
    ).then((_) {
      if (mounted) setState(() {});
      if (l10n.localeName.isEmpty) return;
    });
  }

  Future<void> _openSleepSheet() {
    final PlayerUiState state = _state;
    return _openSheet(
      (BuildContext context) => PlayerSleepSheet(
        active: state.hasSleepTimer,
        onMinutes: (int minutes) {
          Navigator.of(context).pop();
          _controller().startSleepTimer(Duration(minutes: minutes));
        },
        onEndOfVideo: () {
          Navigator.of(context).pop();
          _controller().startSleepTimer(null, endOfVideo: true);
        },
        onCancel: () {
          Navigator.of(context).pop();
          _controller().cancelSleepTimer();
        },
      ),
    );
  }

  Future<void> _openNightSheet() {
    return _openSheet(
      (BuildContext context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setSheetState) {
          return PlayerNightSheet(
            level: _state.nightLevel,
            onChanged: (double value) {
              setSheetState(() {});
              unawaited(_controller().setNightLevel(value));
            },
          );
        },
      ),
    );
  }

  Future<void> _openMoreSheet() {
    return _openSheet(
      // The audio-only row is the stored setting, watched here so the switch
      // moves the moment it is tapped instead of waiting for the sheet to be
      // reopened.
      (BuildContext context) => Consumer(
        builder: (BuildContext ctx, WidgetRef ref, Widget? child) =>
            PlayerMoreSheet(
          audioOnly: ref.watch(settingsControllerProvider).value?.audioOnly ??
              false,
          onAudioOnly: (bool v) => unawaited(_controller().setAudioOnly(v)),
          onPip: () {
            Navigator.of(context).pop();
            unawaited(ref.read(playerApiProvider).enterPip());
          },
          onBookmark: () {
            Navigator.of(context).pop();
            unawaited(_addBookmark());
          },
          onNote: () {
            Navigator.of(context).pop();
            unawaited(_addNote());
          },
          onSleep: () {
            Navigator.of(context).pop();
            unawaited(_openSleepSheet());
          },
          onAspect: () {
            Navigator.of(context).pop();
            unawaited(_controller().cycleAspect());
          },
          onRotate: () {
            Navigator.of(context).pop();
            unawaited(_toggleOrientation());
          },
          onAudioTrack: () {
            Navigator.of(context).pop();
            unawaited(_openSettingsSheet());
          },
          onNightMode: () {
            Navigator.of(context).pop();
            unawaited(_openNightSheet());
          },
          onBookmarks: () {
            Navigator.of(context).pop();
            if (_video != null) {
              context.push('/bookmarks?videoId=${_video!.id}');
            }
          },
          onInfo: () {
            Navigator.of(context).pop();
            _showVideoInfo();
          },
        ),
      ),
    );
  }

  Future<void> _loadExternalSubtitle() async {
    try {
      final DocumentInfoMessage? doc =
          await ref.read(storageApiProvider).pickSubtitleFile();
      if (doc == null) return;
      await _controller().loadExternalSubtitle(doc.uri, 'und');
    } on Object catch (e) {
      if (mounted) showFailureSnackBar(context, failureFromException(e));
    }
  }

  Future<void> _addSecondSubtitle() async {
    try {
      await _controller().pickSecondSubtitle();
    } on Object catch (e) {
      if (mounted) showFailureSnackBar(context, failureFromException(e));
    }
  }

  Future<void> _addBookmark() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextEditingController noteController = TextEditingController();
    final bool? save = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.addBookmark),
        content: TextField(
          controller: noteController,
          decoration: InputDecoration(hintText: l10n.bookmarkNoteHint),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (save != true || _video == null) return;
    await ref.read(bookmarkRepositoryProvider).addBookmark(
          _video!.id,
          _state.position.inMilliseconds,
          noteController.text.trim(),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.bookmarkAdded)),
      );
    }
  }

  Future<void> _addNote() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextEditingController textController = TextEditingController();
    final bool? save = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.addNote),
        content: TextField(
          controller: textController,
          decoration: InputDecoration(hintText: l10n.noteHint),
          maxLines: 3,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (save != true || _video == null) return;
    await ref.read(bookmarkRepositoryProvider).addNote(
          _video!.id,
          _state.position.inMilliseconds,
          textController.text.trim(),
        );
  }

  void _showVideoInfo() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Video video = _video!;
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.videoInfo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(video.name),
            const SizedBox(height: PlayerSizes.gapS),
            Text(
              '${formatDuration(video.duration)} • '
              '${formatFileSize(video.sizeBytes)} • '
              '${formatResolution(video.width, video.height)}',
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PlayerUiState state = _state;
    final bool landscape = state.isLandscape;
    final bool controls = state.controlsVisible && !_sheetOpen;
    // The chrome follows the frame, not the theme: each band of the screen is
    // sampled natively and switches between white glyphs and ink glyphs on its
    // own. Hysteresis (0.62 in, 0.48 out) stops it flickering at the boundary.
    final bool inkTop = PlayerPalette.inkFor(state.topLuminance, _inkTop);
    final bool inkCenter =
        PlayerPalette.inkFor(state.centerLuminance, _inkCenter);
    final bool inkBottom =
        PlayerPalette.inkFor(state.bottomLuminance, _inkBottom);
    _inkTop = inkTop;
    _inkCenter = inkCenter;
    _inkBottom = inkBottom;
    const PlayerPalette palette = PlayerPalette.white;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // The video surface is a platform view. A platform view inside a
          // Transform is composited by Flutter rather than by the system, and
          // on Android that can come out blank, so at the default zoom the
          // surface is handed to the stack untouched, exactly as it was in
          // 1.3.0. The transform only appears once a pinch actually zooms.
          if (state.zoom == 1.0)
            const NativePlayerView()
          else
            Transform.scale(
              scale: state.zoom,
              child: const NativePlayerView(),
            ),
          SubtitleLayer(
            primary: state.visiblePrimaryCues(),
            secondary: state.visibleSecondaryCues(),
            compact: !landscape,
          ),
          _GestureLayer(
            onTap: _toggleControls,
            onLongPressStart: _startBoost,
            onLongPressEnd: _endBoost,
            onDoubleTapLeft: () => _onDoubleTapSeek(false),
            onDoubleTapRight: () => _onDoubleTapSeek(true),
            onDragStart: _onSeekDragStart,
            onHorizontalDrag: _onSeekDrag,
            onDragEnd: _onSeekDragEnd,
            onVerticalDragLeft: (double dy) => _onBrightnessDrag(state, dy),
            onVerticalDragRight: (double dy) => _onVolumeDrag(state, dy),
            onPinch: (double scale, double base) =>
                _controller().setZoom(base * scale),
            onPinchEnd: () => unawaited(_controller().saveZoom()),
            baseZoom: state.zoom,
          ),
          if (state.isBuffering)
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          if (_boostActive)
            const Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: PlayerSizes.topBarPortrait + 8),
                child: _BoostBadge(),
              ),
            ),
          if (_sideIndicatorLeft != null)
            Align(
              alignment: _sideIndicatorLeft!
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlayerSizes.gapXl),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlayerSizes.gapL,
                    vertical: PlayerSizes.gapS,
                  ),
                  decoration: BoxDecoration(
                    color: PlayerColors.scrim,
                    borderRadius: BorderRadius.circular(PlayerSizes.chipRadius),
                  ),
                  child: Text(
                    _sideIndicatorLeft! ? '-10s' : '+10s',
                    style: const TextStyle(
                      color: PlayerColors.onScrim,
                      fontSize: PlayerType.sheetRow,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          if (_previewPath != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: landscape ? 132 : 176,
                ),
                child: _ScrubPreview(
                  path: _previewPath!,
                  timecode: _timecode(
                    Duration(milliseconds: _previewTimeMs ?? 0),
                  ),
                ),
              ),
            ),
          if (_readoutPrimary != null)
            PlayerGestureReadout(
              primary: _readoutPrimary!,
              secondary: _readoutSecondary,
              palette: PlayerPalette.forLuminance(state.centerLuminance),
            ),
          AnimatedOpacity(
            opacity: controls ? 1 : PlayerMotion.hiddenOpacity,
            duration: PlayerMotion.autoHideFade,
            child: IgnorePointer(
              ignoring: !controls,
              child: PlayerControlsOverlay(
                state: state,
                palette: palette,
                inkTop: inkTop,
                inkCenter: inkCenter,
                inkBottom: inkBottom,
                l10n: l10n,
                landscape: landscape,
                onClose: () => Navigator.of(context).maybePop(),
                onMore: () => unawaited(_openMoreSheet()),
                onBookmarks: () {
                  if (_video != null) {
                    context.push('/bookmarks?videoId=${_video!.id}');
                  }
                },
                onAudioTrack: () => unawaited(_openSettingsSheet()),
                onNight: () => unawaited(_openNightSheet()),
                onPip: () => unawaited(ref.read(playerApiProvider).enterPip()),
                onPlayPause: () => unawaited(_controller().togglePlayPause()),
                onSeekBack: () => unawaited(_controller().seekBy(
                      const Duration(seconds: -10),
                    )),
                onSeekForward: () => unawaited(_controller().seekBy(
                      const Duration(seconds: 10),
                    )),
                onSeek: (Duration d) => unawaited(_controller().seekTo(d)),
                onScrubStart: () => _controller().setScrubbing(true),
                onScrubEnd: () => _controller().setScrubbing(false),
                onSubtitles: () => unawaited(_openSettingsSheet()),
                onSpeed: () => unawaited(_openSettingsSheet()),
                onAspect: () => unawaited(_controller().cycleAspect()),
                onAbLoop: () => unawaited(_controller().cycleAbLoop()),
                onLock: () => unawaited(_controller().toggleLock()),
                onFullscreen: _toggleFullscreen,
                onInteract: () => _controller().showControls(),
              ),
            ),
          ),
          if (state.isLocked)
            _LockedOverlay(
              label: l10n.unlock,
              onUnlock: () => unawaited(_controller().toggleLock()),
            ),
          if (state.error != null)
            _ErrorOverlay(
              message: failureMessage(l10n, state.error!),
              onClose: () => Navigator.of(context).maybePop(),
              closeLabel: l10n.cancel,
            ),
          if (_loading)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      ),
    );
  }
}

/// Eases one band of chrome between white glyphs and ink glyphs.
///
/// The colour follows what is behind the band, so the transition is a 200ms
/// cross-fade of every colour in the palette rather than a hard switch.
class AnimatedBand extends StatelessWidget {
  const AnimatedBand({
    required this.ink,
    required this.builder,
    super.key,
  });

  final bool ink;
  final Widget Function(PlayerPalette palette) builder;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: ink ? 1 : 0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      builder: (BuildContext context, double t, Widget? child) =>
          builder(PlayerPalette.lerp(PlayerPalette.white, PlayerPalette.ink, t)),
    );
  }
}

/// The three surfaces that hide and show together.
class PlayerControlsOverlay extends StatelessWidget {
  const PlayerControlsOverlay({
    required this.state,
    required this.palette,
    required this.inkTop,
    required this.inkCenter,
    required this.inkBottom,
    required this.l10n,
    required this.landscape,
    required this.onClose,
    required this.onMore,
    required this.onBookmarks,
    required this.onAudioTrack,
    required this.onNight,
    required this.onPip,
    required this.onPlayPause,
    required this.onSeekBack,
    required this.onSeekForward,
    required this.onSeek,
    required this.onScrubStart,
    required this.onScrubEnd,
    required this.onSubtitles,
    required this.onSpeed,
    required this.onAspect,
    required this.onAbLoop,
    required this.onLock,
    required this.onFullscreen,
    required this.onInteract,
  });

  final PlayerUiState state;
  final PlayerPalette palette;
  final bool inkTop;
  final bool inkCenter;
  final bool inkBottom;
  final AppLocalizations l10n;
  final bool landscape;
  final VoidCallback onClose;
  final VoidCallback onMore;
  final VoidCallback onBookmarks;
  final VoidCallback onAudioTrack;
  final VoidCallback onNight;
  final VoidCallback onPip;
  final VoidCallback onPlayPause;
  final VoidCallback onSeekBack;
  final VoidCallback onSeekForward;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onScrubStart;
  final VoidCallback onScrubEnd;
  final VoidCallback onSubtitles;
  final VoidCallback onSpeed;
  final VoidCallback onAspect;
  final VoidCallback onAbLoop;
  final VoidCallback onLock;
  final VoidCallback onFullscreen;
  final VoidCallback onInteract;

  @override
  Widget build(BuildContext context) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Align(
          alignment: Alignment.topCenter,
          child: AnimatedBand(
            ink: inkTop,
            builder: (PlayerPalette p) => PlayerTopBar(
            title: playerTitle(state.video?.name ?? ''),
            backLabel: l10n.cancel,
            bookmarksLabel: l10n.bookmarks,
            speedLabel: l10n.speed,
            audioLabel: l10n.audioTracks,
            subtitlesLabel: l10n.subtitles,
            onBack: onClose,
            onBookmarks: () {
              onInteract();
              onBookmarks();
            },
            onSpeed: () {
              onInteract();
              onSpeed();
            },
            onAudioTrack: () {
              onInteract();
              onAudioTrack();
            },
            onSubtitles: () {
              onInteract();
              onSubtitles();
            },
            landscape: landscape,
            palette: p,
            ),
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: AnimatedBand(
            ink: inkCenter,
            builder: (PlayerPalette p) => PlayerTransport(
            isPlaying: state.isPlaying,
            playLabel: l10n.play,
            pauseLabel: l10n.pause,
            seekBackLabel: l10n.previous,
            seekForwardLabel: l10n.next,
            onPlayPause: () {
              onInteract();
              onPlayPause();
            },
            onSeekBack: () {
              onInteract();
              onSeekBack();
            },
            onSeekForward: () {
              onInteract();
              onSeekForward();
            },
            landscape: landscape,
            palette: p,
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedBand(
            ink: inkBottom,
            builder: (PlayerPalette p) => Padding(
            padding: EdgeInsets.fromLTRB(
              PlayerSizes.gapS,
              PlayerSizes.gapXl,
              PlayerSizes.gapS,
              landscape ? PlayerSizes.gapM : PlayerSizes.gapL,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // The media strip runs left to right even in Arabic: prev left,
                // next right, bar filling leftwards to rightwards.
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: PlayerSeekBar(
                    position: state.position,
                    duration: state.duration,
                    buffered: state.buffered,
                    onSeek: (Duration d) {
                      onInteract();
                      onSeek(d);
                    },
                    onScrubStart: onScrubStart,
                    onScrubEnd: onScrubEnd,
                    abStartMs: state.abLoopStartMs,
                    abEndMs: state.abLoopEndMs,
                    pendingAMs: state.abPendingStartMs,
                    rtl: false,
                    palette: p,
                  ),
                ),
                SizedBox(
                  height: landscape
                      ? PlayerSizes.gapS
                      : PlayerSizes.gapM,
                ),
                PlayerBottomActions(
                  lockLabel: l10n.lock,
                  abLabel: l10n.abLoop,
                  nightLabel: l10n.nightMode,
                  pipLabel: l10n.pictureInPicture,
                  aspectLabel: l10n.aspectRatio,
                  moreLabel: l10n.moreOptions,
                  fullscreenLabel: l10n.fullscreen,
                  onLock: () {
                    onInteract();
                    onLock();
                  },
                  onAbLoop: () {
                    onInteract();
                    onAbLoop();
                  },
                  onNight: () {
                    onInteract();
                    onNight();
                  },
                  onPip: () {
                    onInteract();
                    onPip();
                  },
                  onAspect: () {
                    onInteract();
                    onAspect();
                  },
                  onMore: () {
                    onInteract();
                    onMore();
                  },
                  onFullscreen: () {
                    onInteract();
                    onFullscreen();
                  },
                  palette: p,
                ),
              ],
            ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One scale recognizer drives tap, double tap, drags and pinch.
class _GestureLayer extends StatefulWidget {
  const _GestureLayer({
    required this.onTap,
    required this.onLongPressStart,
    required this.onLongPressEnd,
    required this.onDoubleTapLeft,
    required this.onDoubleTapRight,
    required this.onDragStart,
    required this.onHorizontalDrag,
    required this.onDragEnd,
    required this.onVerticalDragLeft,
    required this.onVerticalDragRight,
    required this.onPinch,
    required this.onPinchEnd,
    required this.baseZoom,
  });

  final VoidCallback onTap;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;
  final VoidCallback onDoubleTapLeft;
  final VoidCallback onDoubleTapRight;
  final VoidCallback onDragStart;
  final void Function(double dx, double width) onHorizontalDrag;
  final VoidCallback onDragEnd;
  final void Function(double dy) onVerticalDragLeft;
  final void Function(double dy) onVerticalDragRight;
  final void Function(double scale, double baseZoom) onPinch;
  final VoidCallback onPinchEnd;
  final double baseZoom;

  @override
  State<_GestureLayer> createState() => _GestureLayerState();
}

class _GestureLayerState extends State<_GestureLayer> {
  double _pinchBase = 1;
  bool _dragged = false;

  /// Which way the gesture is going, decided once from the dominant direction
  /// at the start, so a vertical drag can never seek and a horizontal drag can
  /// never change the volume.
  _DragAxis? _axis;
  double _accumulatedDx = 0;
  double _accumulatedDy = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPressStart: (LongPressStartDetails details) =>
          widget.onLongPressStart(),
      onLongPressEnd: (LongPressEndDetails details) => widget.onLongPressEnd(),
      onLongPressCancel: widget.onLongPressEnd,
      onDoubleTapDown: (TapDownDetails details) {
        final double width = context.size?.width ?? 1;
        if (details.localPosition.dx < width / 2) {
          widget.onDoubleTapLeft();
        } else {
          widget.onDoubleTapRight();
        }
      },
      onScaleStart: (ScaleStartDetails details) {
        _pinchBase = widget.baseZoom;
        _dragged = false;
        _axis = null;
        _accumulatedDx = 0;
        _accumulatedDy = 0;
        widget.onDragStart();
      },
      onScaleUpdate: (ScaleUpdateDetails details) {
        if (details.pointerCount >= 2) {
          widget.onPinch(details.scale, _pinchBase);
          return;
        }
        final Offset delta = details.focalPointDelta;
        if (delta == Offset.zero) return;
        final double width = context.size?.width ?? 1;
        _accumulatedDx += delta.dx;
        _accumulatedDy += delta.dy;
        if (_axis == null) {
          // 12 logical pixels of travel is enough to know the intent.
          if (_accumulatedDx.abs() < 12 && _accumulatedDy.abs() < 12) return;
          _axis = _accumulatedDx.abs() >= _accumulatedDy.abs()
              ? _DragAxis.horizontal
              : _DragAxis.vertical;
        }
        _dragged = true;
        if (_axis == _DragAxis.horizontal) {
          widget.onHorizontalDrag(delta.dx, width);
          return;
        }
        if (details.localFocalPoint.dx < width / 2) {
          widget.onVerticalDragLeft(delta.dy);
        } else {
          widget.onVerticalDragRight(delta.dy);
        }
      },
      onScaleEnd: (ScaleEndDetails details) {
        widget.onPinchEnd();
        if (_dragged) {
          _dragged = false;
          widget.onDragEnd();
        }
      },
      child: const SizedBox.expand(),
    );
  }
}

class _LockedOverlay extends StatelessWidget {
  const _LockedOverlay({required this.label, required this.onUnlock});

  final String label;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.all(PlayerSizes.gapL),
        child: Semantics(
          button: true,
          label: label,
          child: InkResponse(
            onTap: onUnlock,
            radius: PlayerSizes.touchMin / 2,
            child: Container(
              width: PlayerSizes.touchMin,
              height: PlayerSizes.touchMin,
              decoration: const BoxDecoration(
                color: PlayerColors.scrim,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock,
                color: PlayerColors.onScrim,
                size: PlayerSizes.icon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorOverlay extends StatelessWidget {
  const _ErrorOverlay({
    required this.message,
    required this.onClose,
    required this.closeLabel,
  });

  final String message;
  final VoidCallback onClose;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(PlayerSizes.gapXl),
        padding: const EdgeInsets.all(PlayerSizes.gapL),
        decoration: BoxDecoration(
          color: PlayerColors.scrim,
          borderRadius: BorderRadius.circular(PlayerSizes.sheetRadius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.error_outline,
              color: PlayerColors.onScrim,
              size: PlayerSizes.iconLarge,
            ),
            const SizedBox(height: PlayerSizes.gapM),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PlayerColors.onScrim,
                fontSize: PlayerType.sheetRow,
              ),
            ),
            const SizedBox(height: PlayerSizes.gapM),
            TextButton(
              onPressed: onClose,
              child: Text(
                closeLabel,
                style: const TextStyle(color: PlayerColors.onScrim),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// The display name of the file without its extension.
String playerTitle(String name) {
  final int dot = name.lastIndexOf('.');
  if (dot <= 0) return name;
  return name.substring(0, dot);
}


enum _DragAxis { horizontal, vertical }

/// The 2x badge shown while a long press is boosting playback.
class _BoostBadge extends StatelessWidget {
  const _BoostBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlayerSizes.gapM,
        vertical: PlayerSizes.gapXs,
      ),
      decoration: BoxDecoration(
        color: PlayerColors.scrim,
        borderRadius: BorderRadius.circular(PlayerSizes.chipRadius),
      ),
      child: const Text(
        '2x',
        style: TextStyle(
          color: PlayerColors.onScrim,
          fontSize: PlayerType.sheetRow,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// The frame preview that floats above the seek bar while scrubbing.
class _ScrubPreview extends StatelessWidget {
  const _ScrubPreview({required this.path, required this.timecode});

  final String path;
  final String timecode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PlayerSizes.gapXs),
      decoration: BoxDecoration(
        color: PlayerColors.scrim,
        borderRadius: BorderRadius.circular(PlayerSizes.chipRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(PlayerSizes.gapXs),
            child: Image.file(
              File(path),
              width: 144,
              height: 81,
              fit: BoxFit.cover,
              errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                  const SizedBox(width: 144, height: 81),
            ),
          ),
          const SizedBox(height: PlayerSizes.gapXs),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              timecode,
              style: const TextStyle(
                color: PlayerColors.onScrim,
                fontSize: PlayerType.time,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
