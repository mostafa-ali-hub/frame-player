/// Frame application root.
///
/// Wires theme + locale from Settings, the router, and the optional
/// app lock gate. No network, no analytics, no tracking — by design.
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/core/di/app_providers.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/app_settings.dart';
import 'package:frame/core/theme/app_theme.dart';
import 'package:frame/features/settings/presentation/widgets/app_lock_gate.dart';

class FrameApp extends ConsumerWidget {
  const FrameApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AppSettings> settingsAsync =
        ref.watch(settingsControllerProvider);

    // Native settings that live outside Flutter state: apply them
    // whenever settings load or change (idempotent calls).
    ref.listen<AsyncValue<AppSettings>>(
      settingsControllerProvider,
      (AsyncValue<AppSettings>? previous, AsyncValue<AppSettings> next) {
        next.whenData((AppSettings settings) {
          ref
              .read(playerApiProvider)
              .setScreenshotProtection(settings.screenshotProtection);
          ref
              .read(thumbnailServiceProvider)
              .setCacheLimit(settings.thumbnailCacheLimitBytes);
        });
      },
    );

    return settingsAsync.when(
      data: (AppSettings settings) {
        final ThemeMode themeMode = switch (settings.themeMode) {
          ThemeModeSetting.system => ThemeMode.system,
          ThemeModeSetting.light => ThemeMode.light,
          ThemeModeSetting.dark => ThemeMode.dark,
        };
        final Locale? locale = settings.languageCode == null
            ? null
            : Locale(settings.languageCode!);

        return AppLockGate(
          enabled: settings.appLockEnabled,
          lockService: ref.watch(appLockServiceProvider),
          // A lock that cannot be satisfied turns itself off for good.
          onFailOpen: () => ref
              .read(settingsControllerProvider.notifier)
              .updateSettings(
                (AppSettings current) => current.copyWith(appLockEnabled: false),
              ),
          child: MaterialApp.router(
            title: 'Frame',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            locale: locale,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const <Locale>[
              Locale('en'),
              Locale('ar'),
            ],
            routerConfig: ref.watch(routerProvider),
          ),
        );
      },
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (Object error, StackTrace stack) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: Text('Frame failed to start: $error'),
          ),
        ),
      ),
    );
  }
}
