/// Settings screen (sketch page 16).
///
/// Ten groups: Appearance, Language, Playback, Subtitles, Audio,
/// Gestures, Library, Privacy & Security, Storage & Cache,
/// Accessibility, About & Licenses. Plus the app lock (optional
/// biometric, device-credential fallback, auto-lock, screenshot
/// protection) — sketch page 16.
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/constants/app_constants.dart';
import 'package:frame/core/di/app_providers.dart';
import 'package:frame/core/theme/app_theme.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/app_settings.dart';
import 'package:frame/core/domain/repositories/repositories.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/widgets/widgets.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<AppSettings> settingsAsync =
        ref.watch(settingsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: settingsAsync.when(
        data: (AppSettings settings) =>
            _SettingsList(settings: settings),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, StackTrace s) => Center(
          child: Text(l10n.error_database),
        ),
      ),
    );
  }
}

class _SettingsList extends ConsumerWidget {
  const _SettingsList({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final SettingsController controller =
        ref.read(settingsControllerProvider.notifier);

    Future<void> update(
      AppSettings Function(AppSettings current) patch,
    ) async {
      try {
        await controller.updateSettings(patch);
      } on Object catch (e) {
        if (context.mounted) {
          showFailureSnackBar(context, failureFromException(e));
        }
      }
    }

    return ListView(
      children: <Widget>[
        _GroupTitle(l10n.appearance),
        _SegmentedThemeRow(
          settings: settings,
          onChanged: (ThemeModeSetting mode) => update(
            (AppSettings s) => s.copyWith(themeMode: mode),
          ),
        ),
        ListTile(
          title: Text(l10n.language),
          subtitle: Text(
            settings.languageCode == null
                ? l10n.systemLanguage
                : settings.languageCode == 'ar'
                    ? 'العربية'
                    : 'English',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _pickLanguage(context, ref, settings),
        ),
        _GroupTitle(l10n.playback),
        ListTile(
          title: Text(l10n.defaultSpeed),
          subtitle: Text(_speedLabel(settings.defaultSpeed)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _pickSpeed(context, ref, settings),
        ),
        ListTile(
          title: Text(l10n.nightMode),
          subtitle: Text(
            Localizations.localeOf(context).languageCode == 'ar'
                ? 'تعتيم الشاشة أثناء التشغيل، أقل من سطوع النظام'
                : 'Dims the screen below system brightness during playback',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _pickNightLevel(context, ref),
        ),
        SwitchListTile(
          title: Text(l10n.resumeOnOpen),
          value: settings.resumeOnOpen,
          onChanged: (bool value) => update(
            (AppSettings s) => s.copyWith(resumeOnOpen: value),
          ),
        ),
        SwitchListTile(
          title: Text(l10n.audioOnly),
          subtitle: Text(l10n.audioOnlySettingsHint),
          value: settings.audioOnly,
          onChanged: (bool value) => update(
            (AppSettings s) => s.copyWith(audioOnly: value),
          ),
        ),
        _GroupTitle(l10n.subtitles),
        ListTile(
          title: Text(l10n.subtitleSize),
          subtitle: Text(
            '${(settings.subtitleSize * 100).round()}%',
          ),
          trailing: SizedBox(
            width: 160,
            child: Slider(
              value: settings.subtitleSize.clamp(0.5, 2.0),
              min: 0.5,
              max: 2.0,
              divisions: 6,
              onChanged: (double value) => update(
                (AppSettings s) => s.copyWith(subtitleSize: value),
              ),
            ),
          ),
        ),
        _GroupTitle(l10n.gestures),
        SwitchListTile(
          title: Text(l10n.gestureSeek),
          value: settings.gestureSeekEnabled,
          onChanged: (bool value) => update(
            (AppSettings s) => s.copyWith(gestureSeekEnabled: value),
          ),
        ),
        SwitchListTile(
          title: Text(l10n.gestureBrightness),
          value: settings.gestureBrightnessEnabled,
          onChanged: (bool value) => update(
            (AppSettings s) =>
                s.copyWith(gestureBrightnessEnabled: value),
          ),
        ),
        SwitchListTile(
          title: Text(l10n.gestureVolume),
          value: settings.gestureVolumeEnabled,
          onChanged: (bool value) => update(
            (AppSettings s) =>
                s.copyWith(gestureVolumeEnabled: value),
          ),
        ),
        _GroupTitle(l10n.privacySecurity),
        SwitchListTile(
          title: Text(l10n.historyCollection),
          value: settings.collectHistory,
          onChanged: (bool value) => update(
            (AppSettings s) => s.copyWith(collectHistory: value),
          ),
        ),
        SwitchListTile(
          title: Text(l10n.searchHistoryCollection),
          value: settings.collectSearchHistory,
          onChanged: (bool value) => update(
            (AppSettings s) =>
                s.copyWith(collectSearchHistory: value),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.history),
          title: Text(l10n.clearHistory),
          onTap: () async {
            await ref.read(videoRepositoryProvider).clearHistory();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.historyCleared)),
              );
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete_sweep_outlined),
          title: Text(l10n.clearAppData),
          onTap: () => _clearAppData(context, ref),
        ),
        _GroupTitle(l10n.appLock),
        SwitchListTile(
          title: Text(l10n.appLockBiometric),
          subtitle: Text(l10n.appLock),
          value: settings.appLockEnabled,
          onChanged: (bool value) async {
            if (value) {
              final bool ok = await ref
                  .read(appLockServiceProvider)
                  .authenticate(reason: l10n.lockAuthReason);
              if (!ok) return;
            }
            await update(
              (AppSettings s) => s.copyWith(appLockEnabled: value),
            );
          },
        ),
        ListTile(
          title: Text(l10n.appLockAutoLock),
          subtitle: Text(
            _autoLockLabel(l10n, settings.appLockAutoLockMs),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: settings.appLockEnabled
              ? () => _pickAutoLock(context, ref, settings)
              : null,
        ),
        SwitchListTile(
          title: Text(l10n.screenshotProtection),
          value: settings.screenshotProtection,
          onChanged: (bool value) => update(
            (AppSettings s) =>
                s.copyWith(screenshotProtection: value),
          ),
        ),
        _GroupTitle(l10n.storageCache),
        ListTile(
          title: Text(l10n.thumbnailCacheLimit),
          subtitle: Text(
            _cacheLimitLabel(settings.thumbnailCacheLimitBytes),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _pickCacheLimit(context, ref, settings),
        ),
        ListTile(
          leading: const Icon(Icons.cleaning_services_outlined),
          title: Text(l10n.clearCache),
          onTap: () async {
            await ref
                .read(thumbnailServiceProvider)
                .clearCache();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.cacheCleared)),
              );
            }
          },
        ),
        _GroupTitle(l10n.accessibility),
        SwitchListTile(
          title: Text(l10n.reducedMotion),
          value: settings.reducedMotion,
          onChanged: (bool value) => update(
            (AppSettings s) => s.copyWith(reducedMotion: value),
          ),
        ),
        _GroupTitle(l10n.about),
        ListTile(
          title: Text(l10n.version),
          subtitle: const Text('1.0.0+1'),
        ),
        ListTile(
          title: Text(l10n.openSourceLicenses),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/settings/licenses'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  String _speedLabel(double speed) {
    final String text = speed.toStringAsFixed(2);
    final String trimmed = text.replaceAll(RegExp(r'\.?0+$'), '');
    return '$trimmed×';
  }

  String _autoLockLabel(AppLocalizations l10n, int ms) {
    return switch (ms) {
      0 => l10n.appLockImmediately,
      60000 => l10n.appLockAfter1Min,
      300000 => l10n.appLockAfter5Min,
      _ => l10n.appLockImmediately,
    };
  }

  String _cacheLimitLabel(int bytes) {
    final double mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(0)} MB';
  }

  Future<void> _pickLanguage(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String? choice = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              title: Text(l10n.systemLanguage),
              onTap: () => Navigator.of(context).pop('system'),
            ),
            ListTile(
              title: const Text('العربية'),
              onTap: () => Navigator.of(context).pop('ar'),
            ),
            ListTile(
              title: const Text('English'),
              onTap: () => Navigator.of(context).pop('en'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    await ref.read(settingsControllerProvider.notifier).updateSettings(
          (AppSettings s) => s.copyWith(
            languageCode: choice == 'system' ? null : choice,
          ),
        );
  }

  Future<void> _pickSpeed(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final double? speed = await showModalBottomSheet<double>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final double s in AppConstants.playbackSpeeds)
              ListTile(
                title: Text(_speedLabel(s)),
                trailing:
                    s == settings.defaultSpeed ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(s),
              ),
          ],
        ),
      ),
    );
    if (speed == null) return;
    await ref.read(settingsControllerProvider.notifier).updateSettings(
          (AppSettings s) => s.copyWith(defaultSpeed: speed),
        );
  }

  Future<void> _pickAutoLock(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int? ms = await showModalBottomSheet<int>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final int value in AppConstants.autoLockDelaysMs)
              ListTile(
                title: Text(_autoLockLabel(l10n, value)),
                trailing: value == settings.appLockAutoLockMs
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
    if (ms == null) return;
    ref.read(appLockServiceProvider).setAutoLockDelay(ms);
    await ref.read(settingsControllerProvider.notifier).updateSettings(
          (AppSettings s) => s.copyWith(appLockAutoLockMs: ms),
        );
  }

  Future<void> _pickCacheLimit(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final int? bytes = await showModalBottomSheet<int>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final int mb in <int>[100, 200, 500, 1000])
              ListTile(
                title: Text('$mb MB'),
                trailing:
                    mb * 1024 * 1024 == settings.thumbnailCacheLimitBytes
                        ? const Icon(Icons.check)
                        : null,
                onTap: () =>
                    Navigator.of(context).pop(mb * 1024 * 1024),
              ),
          ],
        ),
      ),
    );
    if (bytes == null) return;
    await ref.read(settingsControllerProvider.notifier).updateSettings(
          (AppSettings s) =>
              s.copyWith(thumbnailCacheLimitBytes: bytes),
        );
    await ref.read(thumbnailServiceProvider).setCacheLimit(bytes);
  }

  Future<void> _clearAppData(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.clearAppData),
        content: Text(l10n.clearAppDataConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final db = ref.read(appDatabaseProvider);
    await db.transaction(() async {
      for (final table in <String>[
        'videos',
        'folders',
        'history',
        'resume_positions',
        'favorites',
        'playlists',
        'playlist_entries',
        'bookmarks',
        'notes',
        'subtitle_prefs',
      ]) {
        await db.customStatement('DELETE FROM $table;');
      }
    });
    await ref.read(thumbnailServiceProvider).clearCache();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.historyCleared)),
      );
    }
  }
}


Future<void> _pickNightLevel(BuildContext context, WidgetRef ref) async {
  final SettingsRepository repo = ref.read(settingsRepositoryProvider);
  final String? raw = await repo.readRaw('night_level');
  double level = (double.tryParse(raw ?? '0') ?? 0).clamp(0.0, 1.0);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => StatefulBuilder(
      builder: (BuildContext c, StateSetter setState) => AlertDialog(
        title: Text(AppLocalizations.of(c)!.nightMode),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Slider(
              value: level,
              divisions: 10,
              onChanged: (double v) => setState(() => level = v),
            ),
            Text(
              level == 0
                  ? AppLocalizations.of(c)!.nightOff
                  : '${(level * 100).round()}%',
              textAlign: TextAlign.center,
              style: Theme.of(c).textTheme.bodyMedium,
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(c)!.cancel),
          ),
          FilledButton(
            onPressed: () async {
              await repo.writeRaw('night_level', level.toStringAsFixed(2));
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: Text(AppLocalizations.of(c)!.save),
          ),
        ],
      ),
    ),
  );
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _SegmentedThemeRow extends StatelessWidget {
  const _SegmentedThemeRow({
    required this.settings,
    required this.onChanged,
  });

  final AppSettings settings;
  final ValueChanged<ThemeModeSetting> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SegmentedButton<ThemeModeSetting>(
        style: SegmentedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(0, 40),
          visualDensity: VisualDensity.compact,
          textStyle: const TextStyle(
            fontSize: 12,
            // The app font, or the segment labels fall back to a Latin
            // face and Arabic comes out as empty boxes.
            fontFamily: AppTheme.arabicFont,
            fontFamilyFallback: <String>[AppTheme.latinFont],
          ),
        ),
        segments: <ButtonSegment<ThemeModeSetting>>[
          ButtonSegment<ThemeModeSetting>(
            value: ThemeModeSetting.system,
            label: Text(
              l10n.themeSystem,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ButtonSegment<ThemeModeSetting>(
            value: ThemeModeSetting.light,
            label: Text(
              l10n.themeLight,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ButtonSegment<ThemeModeSetting>(
            value: ThemeModeSetting.dark,
            label: Text(
              l10n.themeDark,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
        selected: <ThemeModeSetting>{settings.themeMode},
        onSelectionChanged: (Set<ThemeModeSetting> selected) {
          if (selected.isNotEmpty) onChanged(selected.first);
        },
      ),
    );
  }
}
