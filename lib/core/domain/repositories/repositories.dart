/// Repository interfaces (domain layer).
///
/// Every method returns either a value or a [Failure]-carrying result via
/// exceptions that the presentation layer converts with
/// [failureFromException]. Repositories never throw raw platform or
/// database exceptions to the UI.
library;

import 'package:frame/core/errors/failures.dart';
import 'package:frame/core/domain/entities/app_settings.dart';
import 'package:frame/core/domain/entities/entities.dart';

/// Library of videos (index + metadata).
abstract class VideoRepository {
  Stream<List<Video>> watchAll();

  Future<List<Video>> all();

  Future<Video?> byId(String id);

  Future<Video?> byUri(String uri);

  /// Adds a video to the index (or refreshes its metadata).
  /// Returns the stored video.
  Future<Video> indexVideo(Video video);

  /// Removes a video from the index (the file itself is never touched).
  Future<void> removeFromIndex(String id);

  Future<bool> isFavorite(String videoId);

  Future<void> setFavorite(String videoId, bool favorite);

  Future<List<Video>> favorites();

  Future<List<Video>> recentlyAdded({int limit = 20});

  /// Distinct videos played most recently (by play session).
  Future<List<Video>> recentlyPlayed({int limit = 20});

  Future<int?> resumePositionMs(String videoId);

  /// Every saved resume position, keyed by video id.
  Future<Map<String, int>> resumePositions();

  Future<void> saveResumePosition(String videoId, int positionMs);

  Future<void> recordPlay(String videoId, int positionMs);

  Future<void> clearHistory();
}

/// User-selected folders.
abstract class FolderRepository {
  Stream<List<VideoFolder>> watchAll();

  Future<List<VideoFolder>> all();

  Future<VideoFolder> addFolder(VideoFolder folder);

  Future<void> removeFolder(String id);

  Future<void> setHidden(String id, bool hidden);

  Future<void> updateCounts(
    String id, {
    required int videoCount,
    required int totalSizeBytes,
    int totalDurationMs = 0,
  });
}

/// Playlists, including the two smart collections.
abstract class PlaylistRepository {
  Stream<List<Playlist>> watchAll();

  Future<List<Playlist>> all();

  Future<Playlist> create(String name);

  Future<void> rename(String id, String name);

  /// Smart playlists cannot be deleted; returns false in that case.
  Future<bool> delete(String id);

  Future<List<String>> entryVideoIds(String playlistId);

  Future<void> addVideo(String playlistId, String videoId);

  Future<void> removeVideo(String playlistId, String videoId);

  Future<void> reorder(String playlistId, List<String> videoIdsInOrder);

  /// Computed smart collection: all favorites, newest first.
  Future<List<Video>> smartFavorites();

  /// Computed smart collection: videos with 0 < progress < duration.
  Future<List<Video>> smartUnfinished();
}

/// Bookmarks and learning notes.
abstract class BookmarkRepository {
  Future<List<Bookmark>> bookmarksFor(String videoId);

  Future<Bookmark> addBookmark(String videoId, int timeMs, String note);

  Future<void> deleteBookmark(String id);

  Future<List<VideoNote>> notesFor(String videoId);

  Future<VideoNote> addNote(String videoId, int timeMs, String text);

  Future<void> deleteNote(String id);
}

/// App settings store.
abstract class SettingsRepository {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);

  Stream<AppSettings> watch();

  /// Raw key/value access for auxiliary values (e.g. search history).
  Future<String?> readRaw(String key);

  Future<void> writeRaw(String key, String value);

  Future<void> deleteRaw(String key);
}

/// Local search over the indexed library.
abstract class SearchRepository {
  /// Searches indexed videos by normalized query (Arabic + English),
  /// with optional duration/size/format filters.
  Future<List<Video>> search(
    String query, {
    int? minDurationMs,
    int? maxDurationMs,
    int? minSizeBytes,
    int? maxSizeBytes,
    List<String>? formats,
  });
}

/// Typed result wrapper used by use cases that can fail in a way the
/// UI must present. Success carries a value, failure carries a [Failure].
class Result<T> {
  const Result.success(this.value) : failure = null;

  const Result.failure(this.failure) : value = null;

  final T? value;
  final Failure? failure;

  bool get isSuccess => failure == null;
}
