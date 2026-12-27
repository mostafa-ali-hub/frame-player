/// Frame — a personal offline video player.
///
/// Application-wide constants. Nothing here is a secret: no API keys,
/// no endpoints, no credentials of any kind exist in this app by design.
library;

class AppConstants {
  AppConstants._();

  /// Placeholder package name (see README-DEVELOPER.md to change it).
  static const String packageName = 'com.frame.player';

  /// Default thumbnail cache limit (brief section 10).
  static const int defaultThumbnailCacheLimitBytes = 200 * 1024 * 1024;

  /// Maximum number of thumbnails generated concurrently.
  static const int thumbnailConcurrency = 2;

  /// Thumbnail JPEG quality (0-100).
  static const int thumbnailQuality = 75;

  /// Longest supported seek step buttons.
  static const int seekStepSeconds = 10;

  /// Playback speeds offered in the player (0.25x - 2.0x).
  static const List<double> playbackSpeeds = <double>[
    0.25,
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    1.75,
    2.0,
  ];

  /// Video containers the player accepts for indexing.
  /// Actual decoding still depends on the device and Media3 capabilities.
  static const List<String> videoExtensions = <String>[
    'mp4',
    'mkv',
    'webm',
    'mov',
  ];

  /// Subtitle file extensions accepted for external subtitles.
  static const List<String> subtitleExtensions = <String>[
    'srt',
    'vtt',
    'ssa',
    'ass',
  ];

  /// Supported video MIME types for SAF picking.
  static const List<String> videoMimeTypes = <String>[
    'video/mp4',
    'video/x-matroska',
    'video/webm',
    'video/quicktime',
  ];

  /// Auto-lock delays offered in Settings (milliseconds).
  static const List<int> autoLockDelaysMs = <int>[0, 60000, 300000];

  /// Page size for library pagination.
  static const int libraryPageSize = 60;

  /// Debounce for search input (milliseconds).
  static const int searchDebounceMs = 300;
}
