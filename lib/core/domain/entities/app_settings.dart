/// Application settings (key/value store backed by the `settings` table).
///
/// All settings are local. Nothing is synced anywhere.
library;

/// Theme mode chosen by the user.
enum ThemeModeSetting { system, light, dark }

/// Strongly-typed view over the key/value settings store.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeModeSetting.system,
    this.dynamicColors = false,
    this.languageCode,
    this.defaultSpeed = 1.0,
    this.rememberSpeedPerVideo = true,
    this.autoPlayNext = false,
    this.resumeOnOpen = true,
    this.audioOnly = false,
    this.subtitleSize = 1.0,
    this.subtitleLanguage,
    this.gestureSeekEnabled = true,
    this.gestureBrightnessEnabled = true,
    this.gestureVolumeEnabled = true,
    this.doubleTapSeekSeconds = 10,
    this.collectHistory = true,
    this.collectSearchHistory = true,
    this.thumbnailCacheLimitBytes = 200 * 1024 * 1024,
    this.appLockEnabled = false,
    this.appLockAutoLockMs = 0,
    this.screenshotProtection = false,
    this.reducedMotion = false,
    this.sleepTimerMinutes,
  });

  /// Deserializes from the key/value store. Unknown/missing keys keep
  /// their defaults, so old databases stay readable after updates.
  factory AppSettings.fromMap(Map<String, String> map) {
    bool boolOf(String key, bool fallback) {
      final String? raw = map[key];
      if (raw == null) return fallback;
      return raw.toLowerCase() == 'true';
    }

    double doubleOf(String key, double fallback) {
      return double.tryParse(map[key] ?? '') ?? fallback;
    }

    int intOf(String key, int fallback) {
      return int.tryParse(map[key] ?? '') ?? fallback;
    }

    String? stringOf(String key) {
      final String? raw = map[key];
      if (raw == null || raw.isEmpty) return null;
      return raw;
    }

    final String mode = map['theme_mode'] ?? 'system';
    return AppSettings(
      themeMode: ThemeModeSetting.values.firstWhere(
        (ThemeModeSetting e) => e.name == mode,
        orElse: () => ThemeModeSetting.system,
      ),
      dynamicColors: boolOf('dynamic_colors', false),
      languageCode: stringOf('language_code'),
      defaultSpeed: doubleOf('default_speed', 1.0),
      rememberSpeedPerVideo: boolOf('remember_speed_per_video', true),
      autoPlayNext: boolOf('auto_play_next', false),
      resumeOnOpen: boolOf('resume_on_open', true),
      audioOnly: boolOf('audio_only', false),
      subtitleSize: doubleOf('subtitle_size', 1.0),
      subtitleLanguage: stringOf('subtitle_language'),
      gestureSeekEnabled: boolOf('gesture_seek', true),
      gestureBrightnessEnabled: boolOf('gesture_brightness', true),
      gestureVolumeEnabled: boolOf('gesture_volume', true),
      doubleTapSeekSeconds: intOf('double_tap_seek_seconds', 10),
      collectHistory: boolOf('collect_history', true),
      collectSearchHistory: boolOf('collect_search_history', true),
      thumbnailCacheLimitBytes:
          intOf('thumbnail_cache_limit_bytes', 200 * 1024 * 1024),
      appLockEnabled: boolOf('app_lock_enabled', false),
      appLockAutoLockMs: intOf('app_lock_auto_lock_ms', 0),
      screenshotProtection: boolOf('screenshot_protection', false),
      reducedMotion: boolOf('reduced_motion', false),
      sleepTimerMinutes: intOf('sleep_timer_minutes', 0) == 0
          ? null
          : intOf('sleep_timer_minutes', 0),
    );
  }

  final ThemeModeSetting themeMode;
  final bool dynamicColors;

  /// `null` means "follow the device language".
  final String? languageCode;

  final double defaultSpeed;
  final bool rememberSpeedPerVideo;
  final bool autoPlayNext;
  final bool resumeOnOpen;

  /// Keep the sound going when the screen locks or the app goes to the
  /// background. Off by default: with it off, playback pauses as soon as the
  /// player leaves the foreground.
  final bool audioOnly;

  final double subtitleSize;
  final String? subtitleLanguage;

  final bool gestureSeekEnabled;
  final bool gestureBrightnessEnabled;
  final bool gestureVolumeEnabled;
  final int doubleTapSeekSeconds;

  final bool collectHistory;
  final bool collectSearchHistory;
  final int thumbnailCacheLimitBytes;

  final bool appLockEnabled;
  final int appLockAutoLockMs;
  final bool screenshotProtection;

  final bool reducedMotion;
  final int? sleepTimerMinutes;

  /// Nullable fields use a sentinel so callers can explicitly clear them
  /// (pass null) instead of keeping the old value.
  static const Object _unset = Object();

  AppSettings copyWith({
    ThemeModeSetting? themeMode,
    bool? dynamicColors,
    Object? languageCode = _unset,
    double? defaultSpeed,
    bool? rememberSpeedPerVideo,
    bool? autoPlayNext,
    bool? resumeOnOpen,
    bool? audioOnly,
    double? subtitleSize,
    Object? subtitleLanguage = _unset,
    bool? gestureSeekEnabled,
    bool? gestureBrightnessEnabled,
    bool? gestureVolumeEnabled,
    int? doubleTapSeekSeconds,
    bool? collectHistory,
    bool? collectSearchHistory,
    int? thumbnailCacheLimitBytes,
    bool? appLockEnabled,
    int? appLockAutoLockMs,
    bool? screenshotProtection,
    bool? reducedMotion,
    Object? sleepTimerMinutes = _unset,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      dynamicColors: dynamicColors ?? this.dynamicColors,
      languageCode: languageCode == _unset
          ? this.languageCode
          : languageCode as String?,
      defaultSpeed: defaultSpeed ?? this.defaultSpeed,
      rememberSpeedPerVideo:
          rememberSpeedPerVideo ?? this.rememberSpeedPerVideo,
      autoPlayNext: autoPlayNext ?? this.autoPlayNext,
      resumeOnOpen: resumeOnOpen ?? this.resumeOnOpen,
      audioOnly: audioOnly ?? this.audioOnly,
      subtitleSize: subtitleSize ?? this.subtitleSize,
      subtitleLanguage: subtitleLanguage == _unset
          ? this.subtitleLanguage
          : subtitleLanguage as String?,
      gestureSeekEnabled: gestureSeekEnabled ?? this.gestureSeekEnabled,
      gestureBrightnessEnabled:
          gestureBrightnessEnabled ?? this.gestureBrightnessEnabled,
      gestureVolumeEnabled:
          gestureVolumeEnabled ?? this.gestureVolumeEnabled,
      doubleTapSeekSeconds:
          doubleTapSeekSeconds ?? this.doubleTapSeekSeconds,
      collectHistory: collectHistory ?? this.collectHistory,
      collectSearchHistory:
          collectSearchHistory ?? this.collectSearchHistory,
      thumbnailCacheLimitBytes:
          thumbnailCacheLimitBytes ?? this.thumbnailCacheLimitBytes,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      appLockAutoLockMs: appLockAutoLockMs ?? this.appLockAutoLockMs,
      screenshotProtection:
          screenshotProtection ?? this.screenshotProtection,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      sleepTimerMinutes: sleepTimerMinutes == _unset
          ? this.sleepTimerMinutes
          : sleepTimerMinutes as int?,
    );
  }

  /// Serializes to the key/value store.
  Map<String, String> toMap() {
    return <String, String>{
      'theme_mode': themeMode.name,
      'dynamic_colors': dynamicColors.toString(),
      'language_code': languageCode ?? '',
      'default_speed': defaultSpeed.toString(),
      'remember_speed_per_video': rememberSpeedPerVideo.toString(),
      'auto_play_next': autoPlayNext.toString(),
      'resume_on_open': resumeOnOpen.toString(),
      'audio_only': audioOnly.toString(),
      'subtitle_size': subtitleSize.toString(),
      'subtitle_language': subtitleLanguage ?? '',
      'gesture_seek': gestureSeekEnabled.toString(),
      'gesture_brightness': gestureBrightnessEnabled.toString(),
      'gesture_volume': gestureVolumeEnabled.toString(),
      'double_tap_seek_seconds': doubleTapSeekSeconds.toString(),
      'collect_history': collectHistory.toString(),
      'collect_search_history': collectSearchHistory.toString(),
      'thumbnail_cache_limit_bytes':
          thumbnailCacheLimitBytes.toString(),
      'app_lock_enabled': appLockEnabled.toString(),
      'app_lock_auto_lock_ms': appLockAutoLockMs.toString(),
      'screenshot_protection': screenshotProtection.toString(),
      'reduced_motion': reducedMotion.toString(),
      'sleep_timer_minutes': (sleepTimerMinutes ?? 0).toString(),
    };
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.themeMode == themeMode &&
        other.dynamicColors == dynamicColors &&
        other.languageCode == languageCode &&
        other.defaultSpeed == defaultSpeed &&
        other.rememberSpeedPerVideo == rememberSpeedPerVideo &&
        other.autoPlayNext == autoPlayNext &&
        other.resumeOnOpen == resumeOnOpen &&
        other.audioOnly == audioOnly &&
        other.subtitleSize == subtitleSize &&
        other.subtitleLanguage == subtitleLanguage &&
        other.gestureSeekEnabled == gestureSeekEnabled &&
        other.gestureBrightnessEnabled == gestureBrightnessEnabled &&
        other.gestureVolumeEnabled == gestureVolumeEnabled &&
        other.doubleTapSeekSeconds == doubleTapSeekSeconds &&
        other.collectHistory == collectHistory &&
        other.collectSearchHistory == collectSearchHistory &&
        other.thumbnailCacheLimitBytes == thumbnailCacheLimitBytes &&
        other.appLockEnabled == appLockEnabled &&
        other.appLockAutoLockMs == appLockAutoLockMs &&
        other.screenshotProtection == screenshotProtection &&
        other.reducedMotion == reducedMotion &&
        other.sleepTimerMinutes == sleepTimerMinutes;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        themeMode,
        dynamicColors,
        languageCode,
        defaultSpeed,
        rememberSpeedPerVideo,
        autoPlayNext,
        resumeOnOpen,
        audioOnly,
        subtitleSize,
        subtitleLanguage,
        gestureSeekEnabled,
        gestureBrightnessEnabled,
        gestureVolumeEnabled,
        doubleTapSeekSeconds,
        collectHistory,
        collectSearchHistory,
        thumbnailCacheLimitBytes,
        appLockEnabled,
        appLockAutoLockMs,
        screenshotProtection,
        reducedMotion,
        sleepTimerMinutes,
      ]);
}
