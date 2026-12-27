/// Home screen state (sketch page 8).
///
/// Sections are derived from the repositories:
/// - Continue Watching: recently played videos with 0 < progress < 100%.
/// - Recently Added / Favorites / Recently Played / Folders.
/// Opening a file or adding a folder goes through SAF and indexes
/// the picked videos into the library.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/services/storage_service.dart';

final FutureProvider<List<Video>> continueWatchingProvider =
    FutureProvider<List<Video>>((Ref ref) async {
  final List<Video> played =
      await ref.watch(videoRepositoryProvider).recentlyPlayed(limit: 20);
  return played
      .where(
        (Video v) => v.progressFraction > 0 && v.progressFraction < 1,
      )
      .toList();
});

final FutureProvider<List<Video>> recentlyAddedProvider =
    FutureProvider<List<Video>>((Ref ref) async {
  return ref.watch(videoRepositoryProvider).recentlyAdded(limit: 12);
});

final FutureProvider<List<Video>> favoritesProvider =
    FutureProvider<List<Video>>((Ref ref) async {
  return ref.watch(videoRepositoryProvider).favorites();
});

final FutureProvider<List<Video>> recentlyPlayedProvider =
    FutureProvider<List<Video>>((Ref ref) async {
  return ref.watch(videoRepositoryProvider).recentlyPlayed(limit: 10);
});

final StreamProvider<List<VideoFolder>> foldersProvider =
    StreamProvider<List<VideoFolder>>((Ref ref) {
  return ref.watch(folderRepositoryProvider).watchAll();
});

/// Handles the SAF flows from the Home screen.
class HomeActions extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue<void>.data(null);

  /// Opens the SAF video picker, indexes the picked files, and returns
  /// the first picked video (so the UI can open the player).
  Future<Video?> openVideoFile() async {
    state = const AsyncValue<void>.loading();
    try {
      final StorageService storage = ref.read(storageServiceProvider);
      final List<DocumentInfoMessage> docs =
          await storage.pickVideoFiles();
      if (docs.isEmpty) {
        state = const AsyncValue<void>.data(null);
        return null;
      }
      Video? first;
      for (final DocumentInfoMessage doc in docs) {
        final Video existing = await _indexDoc(storage, doc);
        first ??= existing;
      }
      state = const AsyncValue<void>.data(null);
      return first;
    } on Object catch (e, s) {
      state = AsyncValue<void>.error(e, s);
      rethrow;
    }
  }

  /// Opens the SAF folder picker, scans the tree and indexes its videos.
  Future<VideoFolder?> addFolder() async {
    state = const AsyncValue<void>.loading();
    try {
      final StorageService storage = ref.read(storageServiceProvider);
      final FolderScanResult? result = await storage.pickFolder();
      if (result == null) {
        state = const AsyncValue<void>.data(null);
        return null;
      }
      final VideoFolder folder = VideoFolder(
        id: const Uuid().v4(),
        uri: result.uri,
        name: result.name,
        videoCount: result.videoCount,
        totalSizeBytes: result.totalSizeBytes,
        totalDurationMs: result.videos.fold<int>(
          0,
          (int sum, DocumentInfoMessage doc) => sum + doc.durationMs,
        ),
      );
      await ref.read(folderRepositoryProvider).addFolder(folder);
      for (final DocumentInfoMessage doc in result.videos) {
        await _indexDoc(storage, doc);
      }
      // Refresh all section providers.
      ref.invalidate(continueWatchingProvider);
      ref.invalidate(recentlyAddedProvider);
      state = const AsyncValue<void>.data(null);
      return folder;
    } on Object catch (e, s) {
      state = AsyncValue<void>.error(e, s);
      rethrow;
    }
  }

  Future<Video> _indexDoc(
    StorageService storage,
    DocumentInfoMessage doc,
  ) async {
    final videos = ref.read(videoRepositoryProvider);
    final Video? existing = await videos.byUri(doc.uri);
    if (existing != null) return existing;
    return videos.indexVideo(storage.toVideo(doc));
  }
}

final NotifierProvider<HomeActions, AsyncValue<void>> homeActionsProvider =
    NotifierProvider<HomeActions, AsyncValue<void>>(HomeActions.new);
