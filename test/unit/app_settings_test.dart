import 'package:flutter_test/flutter_test.dart';
import 'package:frame/core/domain/entities/app_settings.dart';

void main() {
  group('AppSettings', () {
    test('defaults are the brief defaults', () {
      const AppSettings settings = AppSettings();
      expect(settings.themeMode, ThemeModeSetting.system);
      expect(settings.defaultSpeed, 1.0);
      expect(settings.resumeOnOpen, isTrue);
      expect(settings.collectHistory, isTrue);
      expect(settings.appLockEnabled, isFalse);
      expect(settings.appLockAutoLockMs, 0);
      expect(settings.thumbnailCacheLimitBytes, 200 * 1024 * 1024);
      expect(settings.languageCode, isNull);
    });

    test('toMap/fromMap round-trips every field', () {
      const AppSettings original = AppSettings(
        themeMode: ThemeModeSetting.dark,
        dynamicColors: true,
        languageCode: 'ar',
        defaultSpeed: 1.5,
        rememberSpeedPerVideo: true,
        autoPlayNext: false,
        resumeOnOpen: false,
        subtitleSize: 1.25,
        subtitleLanguage: 'ar',
        gestureSeekEnabled: false,
        gestureBrightnessEnabled: false,
        gestureVolumeEnabled: false,
        doubleTapSeekSeconds: 5,
        collectHistory: false,
        collectSearchHistory: false,
        thumbnailCacheLimitBytes: 100 * 1024 * 1024,
        appLockEnabled: true,
        appLockAutoLockMs: 60000,
        screenshotProtection: true,
        reducedMotion: true,
        sleepTimerMinutes: 30,
      );
      final AppSettings restored = AppSettings.fromMap(original.toMap());
      expect(restored, original);
    });

    test('fromMap keeps defaults for unknown/missing keys', () {
      final AppSettings restored = AppSettings.fromMap(<String, String>{
        'theme_mode': 'dark',
        'unknown_future_key': 'zzz',
      });
      expect(restored.themeMode, ThemeModeSetting.dark);
      expect(restored.defaultSpeed, 1.0);
      expect(restored.languageCode, isNull);
    });

    test('copyWith can clear a nullable field (sentinel)', () {
      const AppSettings settings = AppSettings(languageCode: 'ar');
      final AppSettings cleared = settings.copyWith(languageCode: null);
      expect(cleared.languageCode, isNull);
      final AppSettings kept = settings.copyWith();
      expect(kept.languageCode, 'ar');
    });

    test('equality is by value', () {
      expect(const AppSettings(), const AppSettings());
      expect(
        const AppSettings(themeMode: ThemeModeSetting.light),
        isNot(const AppSettings()),
      );
    });
  });
}
