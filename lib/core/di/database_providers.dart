/// Dependency injection — database, repositories, services.
///
/// This file wires the data layer. The UI layer providers live in
/// [app_providers.dart]. Nothing here imports the presentation layer,
/// so the dependency graph stays acyclic.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/core/data/repositories/repositories_impl.dart';
import 'package:frame/core/database/app_database.dart';
import 'package:frame/core/domain/repositories/repositories.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/services/app_lock_service.dart';
import 'package:frame/core/services/secure_store.dart';
import 'package:frame/core/services/storage_service.dart';
import 'package:frame/core/services/thumbnail_service.dart';

// ---------------------------------------------------------------------------
// Native channel clients (Pigeon generated)
// ---------------------------------------------------------------------------

final Provider<PlayerApi> playerApiProvider =
    Provider<PlayerApi>((Ref ref) => PlayerApi());

final Provider<StorageApi> storageApiProvider =
    Provider<StorageApi>((Ref ref) => StorageApi());

final Provider<ThumbnailApi> thumbnailApiProvider =
    Provider<ThumbnailApi>((Ref ref) => ThumbnailApi());

// ---------------------------------------------------------------------------
// Database + repositories
// ---------------------------------------------------------------------------

final Provider<AppDatabase> appDatabaseProvider =
    Provider<AppDatabase>((Ref ref) {
  final AppDatabase db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final Provider<VideoRepository> videoRepositoryProvider =
    Provider<VideoRepository>((Ref ref) {
  return VideoRepositoryImpl(ref.watch(appDatabaseProvider));
});

final Provider<FolderRepository> folderRepositoryProvider =
    Provider<FolderRepository>((Ref ref) {
  return FolderRepositoryImpl(ref.watch(appDatabaseProvider));
});

final Provider<PlaylistRepository> playlistRepositoryProvider =
    Provider<PlaylistRepository>((Ref ref) {
  return PlaylistRepositoryImpl(ref.watch(appDatabaseProvider));
});

final Provider<BookmarkRepository> bookmarkRepositoryProvider =
    Provider<BookmarkRepository>((Ref ref) {
  return BookmarkRepositoryImpl(ref.watch(appDatabaseProvider));
});

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((Ref ref) {
  return SettingsRepositoryImpl(ref.watch(appDatabaseProvider));
});

final Provider<SearchRepository> searchRepositoryProvider =
    Provider<SearchRepository>((Ref ref) {
  return SearchRepositoryImpl(
    ref.watch(appDatabaseProvider).videoDao,
  );
});

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<StorageService> storageServiceProvider =
    Provider<StorageService>((Ref ref) {
  return StorageService(ref.watch(storageApiProvider));
});

final Provider<ThumbnailService> thumbnailServiceProvider =
    Provider<ThumbnailService>((Ref ref) {
  return ThumbnailService(ref.watch(thumbnailApiProvider));
});

final Provider<SecureStore> secureStoreProvider =
    Provider<SecureStore>((Ref ref) => SecureStore());

final Provider<AppLockService> appLockServiceProvider =
    Provider<AppLockService>((Ref ref) => AppLockService());
