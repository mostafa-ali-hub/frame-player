// Pigeon API definitions — Frame native platform channels.
//
// Run code generation with:
//   dart run pigeon --input pigeons/frame_api.dart
//
// This generates:
//   - lib/core/player/generated/frame_api.g.dart (Dart side)
//   - android/app/src/main/kotlin/com/frame/player/FrameApi.g.kt
//     (Kotlin side; do not edit by hand)
//
// Design rules (brief section 2 + 6):
// - No raw video bytes cross the channel — only URIs, ids and typed events.
// - One native ExoPlayer instance is the single source of truth.
// - Playback state flows native -> Dart as typed events;
//   commands flow Dart -> native as typed calls.

import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/player/generated/frame_api.g.dart',
    kotlinOut:
        'android/app/src/main/kotlin/com/frame/player/FrameApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.frame.player'),
    // Note: Pigeon 31 treats `copyrightHeader` as a file path, not
    // header text, so no header is set here; the generated files
    // carry the standard Pigeon "generated code" notice instead.
  ),
)
/// Current playback state snapshot (polled by Dart + pushed on change).
class PlayerStateMessage {
  PlayerStateMessage({
    required this.isPlaying,
    required this.positionMs,
    required this.durationMs,
    required this.bufferedMs,
    required this.speed,
    required this.volume,
    required this.repeatMode,
    required this.isBuffering,
    required this.hasNext,
    required this.hasPrevious,
    this.errorCode,
    this.errorMessage,
  });

  bool isPlaying;
  int positionMs;
  int durationMs;
  int bufferedMs;
  double speed;
  double volume;

  /// off | one | all
  String repeatMode;
  bool isBuffering;
  bool hasNext;
  bool hasPrevious;
  String? errorCode;
  String? errorMessage;
}

/// An audio or subtitle track exposed by the player.
class TrackMessage {
  TrackMessage({
    required this.id,
    required this.kind,
    required this.label,
    required this.language,
    required this.isSelected,
    required this.isExternal,
  });

  String id;

  /// audio | subtitle
  String kind;
  String label;
  String language;
  bool isSelected;
  bool isExternal;
}

/// A typed playback error (never a raw stack trace).
class PlayerErrorMessage {
  PlayerErrorMessage({
    required this.code,
    required this.message,
    required this.kind,
  });

  /// e.g. unsupported_codec, corrupt_file, decoder_failed
  String code;
  String message;

  /// playback | decoder | io | drm | unknown
  String kind;
}

/// One subtitle cue, timed in milliseconds on the media timeline.
class CueMessage {
  CueMessage({
    required this.startMs,
    required this.endMs,
    required this.text,
  });

  int startMs;
  int endMs;
  String text;
}

/// Metadata for a document picked through SAF.
class DocumentInfoMessage {
  DocumentInfoMessage({
    required this.uri,
    required this.name,
    required this.sizeBytes,
    required this.mimeType,
    required this.durationMs,
    required this.width,
    required this.height,
  });

  String uri;
  String name;
  int sizeBytes;
  String mimeType;

  /// -1 when unknown (non-video or unreadable).
  int durationMs;
  int width;
  int height;
}

/// Result of scanning a SAF folder tree for videos.
class FolderScanResult {
  FolderScanResult({
    required this.uri,
    required this.name,
    required this.videoCount,
    required this.totalSizeBytes,
    required this.videos,
  });

  String uri;
  String name;
  int videoCount;
  int totalSizeBytes;
  List<DocumentInfoMessage> videos;
}

@HostApi()
abstract class PlayerApi {
  /// Loads a queue of content URIs and starts at [startIndex] / [positionMs].
  void loadQueue(List<String> uris, int startIndex, int positionMs);

  void play();

  void pause();

  void seekTo(int positionMs);

  void setSpeed(double speed);

  /// Pitch correction: true keeps the voice at its natural pitch when the
  /// speed changes; false lets the pitch follow the speed.
  void setPitchCorrection(bool enabled);

  /// Audio only: disables the video track so playback keeps running with the
  /// screen off.
  void setAudioOnly(bool enabled);

  void setVolume(double volume);

  /// 0.01 - 1.0 (window brightness for the player activity).
  void setScreenBrightness(double brightness);

  /// off | one | all
  void setRepeatMode(String mode);

  /// A-B loop in milliseconds; null clears the loop.
  void setAbLoop(int? startMs, int? endMs);

  void selectTrack(String trackId);

  void loadExternalSubtitle(String uri, String language);

  /// Aspect mode: fit | fill | crop | stretch (PlayerView resize mode).
  void setAspectMode(String mode);

  /// Shows or hides Media3's own subtitle rendering. Frame draws subtitles in
  /// Dart when a delay or a second track is in use, and hides the native layer
  /// so text is never doubled.
  void setNativeSubtitleVisible(bool visible);

  /// Matches the display refresh rate to the video frame rate where the panel
  /// supports it.
  void setRefreshRateMatch(bool enabled);

  /// Toggles FLAG_SECURE on the activity window (screenshot protection).
  void setScreenshotProtection(bool enabled);

  PlayerStateMessage getState();

  List<TrackMessage> getTracks();

  void next();

  void previous();

  void enterPip();

  /// Releases the player. The service keeps the MediaSession alive
  /// only while playback is active; call on dispose.
  void release();
}

/// Events pushed from native to Flutter.
@FlutterApi()
abstract class PlayerEventsApi {
  void onStateChanged(PlayerStateMessage state);

  void onError(PlayerErrorMessage error);

  void onTracksChanged(List<TrackMessage> tracks);

  void onPipChanged(bool inPip);

  /// Newly decoded subtitle cues (embedded tracks). Frame renders them itself.
  void onCues(List<CueMessage> cues);

  /// Frame rate of the selected video track, 0 when unknown.
  void onVideoFrameRate(double frameRate);

  /// Average luminance (0-1) of the top, centre and bottom thirds of the frame
  /// currently on screen. Sampled on a throttle, never per frame.
  void onLuminance(double top, double center, double bottom);
}

@HostApi()
abstract class StorageApi {
  /// Opens the SAF file picker (video files, multiple). Returns picked files.
  ///
  /// Async: the system picker is an activity result, so the native side
  /// completes the call when the user picks or cancels.
  @async
  List<DocumentInfoMessage> pickVideoFiles();

  /// Opens the SAF picker for a single subtitle file (srt/vtt/ssa/ass).
  @async
  DocumentInfoMessage? pickSubtitleFile();

  /// Opens the SAF folder picker (ACTION_OPEN_DOCUMENT_TREE).
  /// Returns the scan result, or null when the user cancels.
  @async
  FolderScanResult? pickFolder();

  /// Lists video files under a previously granted tree URI.
  @async
  List<DocumentInfoMessage> listVideosInFolder(String treeUri);

  DocumentInfoMessage? getDocumentInfo(String uri);

  /// Reads a text file (subtitle) through SAF, capped at [maxBytes].
  /// Returns an empty string when it cannot be read.
  String readTextFile(String uri, int maxBytes);

  bool hasPersistedPermission(String uri);

  void releasePermission(String uri);
  /// A subtitle file sitting next to the video with the same base name
  /// (`.srt`, `.vtt`, `.ass`), or null when there is none or the folder is not
  /// readable under the current URI grants.
  String? findSidecarSubtitle(String videoUri);

}

@HostApi()
abstract class ThumbnailApi {
  /// Returns the absolute path of a cached JPEG thumbnail for [uri]
  /// at [timeMs], or an empty string when no frame can be extracted.
  /// Thumbnails are generated on a background thread with bounded
  /// concurrency and a bounded cache (see ThumbnailService).
  @async
  String getThumbnail(String uri, int timeMs, int maxWidth);

  void clearCache();

  int cacheSizeBytes();

  /// Sets the thumbnail cache limit in bytes (default 200 MB).
  /// The native side evicts oldest files when the limit is exceeded.
  void setCacheLimitBytes(int limitBytes);
}
