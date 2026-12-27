/// Dependency injection — UI layer (settings + player).
///
/// Depends on [database_providers.dart] only; the presentation layer
/// imports this file.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';

import 'package:frame/core/domain/entities/app_settings.dart';
import 'package:frame/core/player/player_controller.dart';
import 'package:frame/core/player/player_state.dart';
import 'package:frame/core/di/database_providers.dart';

// ---------------------------------------------------------------------------
// Settings (single source of truth for theme/locale/playback prefs)
// ---------------------------------------------------------------------------

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    return ref.watch(settingsRepositoryProvider).load();
  }

  /// Applies a settings patch and persists it.
  /// Named `updateSettings` (not `update`) because AsyncNotifier
  /// already defines `update` with a different signature.
  Future<void> updateSettings(
    AppSettings Function(AppSettings current) patch,
  ) async {
    final AppSettings current = state.value ?? const AppSettings();
    final AppSettings next = patch(current);
    state = AsyncValue<AppSettings>.data(next);
    await ref.watch(settingsRepositoryProvider).save(next);
  }

  Future<void> reload() async {
    state = const AsyncValue<AppSettings>.loading();
    state = AsyncValue<AppSettings>.data(
      await ref.watch(settingsRepositoryProvider).load(),
    );
  }
}

final AsyncNotifierProvider<SettingsController, AppSettings>
    settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

// ---------------------------------------------------------------------------
// Player
// ---------------------------------------------------------------------------

final NotifierProvider<PlayerController, PlayerUiState>
    playerControllerProvider =
    NotifierProvider<PlayerController, PlayerUiState>(
  PlayerController.new,
);

/// The router is created exactly once for the app's lifetime. Building it in
/// FrameApp.build() created a fresh GoRouter on every rebuild, which reset
/// navigation to /home and tore down the current screen's state: every button
/// that changed a setting appeared to bounce the user back to the home tab.
final Provider<GoRouter> routerProvider = Provider<GoRouter>(
  (Ref ref) => createRouter(),
);
