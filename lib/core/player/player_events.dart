/// Bridge from native Pigeon events to the Dart player controller.
///
/// Registered once in main() via `PlayerEventsApi.setUp(...)`.
/// The player page installs its callbacks when it mounts and clears
/// them when it unmounts, so events never reach a disposed controller.
library;

import 'package:frame/core/player/generated/frame_api.g.dart';

/// Static dispatcher — the player page owns the callbacks.
class PlayerEventDispatcher {
  PlayerEventDispatcher._();

  static void Function(PlayerStateMessage state)? onStateChanged;
  static void Function(PlayerErrorMessage error)? onError;
  static void Function(List<TrackMessage> tracks)? onTracksChanged;
  static void Function(bool inPip)? onPipChanged;
  static void Function(List<CueMessage> cues)? onCues;
  static void Function(double frameRate)? onVideoFrameRate;
  static void Function(double top, double center, double bottom)? onLuminance;
}

class FramePlayerEvents implements PlayerEventsApi {
  @override
  void onStateChanged(PlayerStateMessage state) {
    PlayerEventDispatcher.onStateChanged?.call(state);
  }

  @override
  void onError(PlayerErrorMessage error) {
    PlayerEventDispatcher.onError?.call(error);
  }

  @override
  void onTracksChanged(List<TrackMessage> tracks) {
    PlayerEventDispatcher.onTracksChanged?.call(tracks);
  }

  @override
  void onPipChanged(bool inPip) {
    PlayerEventDispatcher.onPipChanged?.call(inPip);
  }

  @override
  void onCues(List<CueMessage> cues) {
    PlayerEventDispatcher.onCues?.call(cues);
  }

  @override
  void onVideoFrameRate(double frameRate) {
    PlayerEventDispatcher.onVideoFrameRate?.call(frameRate);
  }

  @override
  void onLuminance(double top, double center, double bottom) {
    PlayerEventDispatcher.onLuminance?.call(top, center, bottom);
  }
}
