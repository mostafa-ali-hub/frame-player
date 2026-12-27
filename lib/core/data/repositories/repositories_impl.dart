/// Repository implementations (data layer).
///
/// All implementations talk to Drift DAOs only. They translate
/// low-level errors into typed failures and never expose database
/// details to the domain layer. Files are never deleted from disk here:
/// removing a video only removes its index row.
library;

import 'package:drift/drift.dart' as drift;
import 'package:uuid/uuid.dart';

import 'package:frame/core/database/app_database.dart' as db;
import 'package:frame/core/domain/entities/app_settings.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/domain/repositories/repositories.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/errors/failures.dart';
import 'package:frame/core/data/mappers.dart';

final Uuid _uuid = Uuid();

class VideoRepositoryImpl implements VideoRepository {
  VideoRepositoryImpl(this._database)
      : _dao = _database.videoDao,
        _historyDao = _database.historyDao;

  final db.AppDatabase _database;
  final db.VideoDao _dao;
  final db.HistoryDao _historyDao;

  @override
  Stream<List<Video>> watchAll() {
    return _dao.watchAllVideos().asyncMap(_enrich);
  }

  Future<List<Video>> _enrich(List<db.Video> rows) async {
    if (rows.isEmpty) return <Video>[];
    final List<db.ResumePosition> positions = await _database
        .select(_database.resumePositions)
        .get();
    final Map<String, int> positionByVideo = <String, int>{
      for (final db.ResumePosition p in positions) p.videoId: p.positionMs,
    };
    final List<db.Favorite> favs =
        await _database.select(_database.favorites).get();
    final Set<String> favoriteIds = <String>{
      for (final db.Favorite f in favs) f.videoId,
    };
    return <Video>[
      for (final db.Video row in rows)
        videoFromRow(
          row,
          progressMs: positionByVideo[row.id] ?? 0,
          favorite: favoriteIds.contains(row.id),
        ),
    ];
  }

  @override
  Future<List<Video>> all() async {
    final List<db.Video> rows = await _dao.allVideos();
    return _enrich(rows);
  }

  @override
  Future<Video?> byId(String id) async {
    final db.Video? row = await _dao.videoById(id);
    if (row == null) return null;
    final List<Video> enriched = await _enrich(<db.Video>[row]);
    return enriched.first;
  }

  @override
  Future<Video?> byUri(String uri) async {
    final db.Video? row = await _dao.videoByUri(uri);
    if (row == null) return null;
    final List<Video> enriched = await _enrich(<db.Video>[row]);
    return enriched.first;
  }

  @override
  Future<Video> indexVideo(Video video) async {
    try {
      requireResolvableUri(video.uri);
      await _dao.upsertVideo(videoToCompanion(video));
      final Video? stored = await byId(video.id);
      return stored ?? video;
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  @override
  Future<void> removeFromIndex(String id) async {
    await _database.transaction(() async {
      await _dao.deleteVideo(id);
      await (_database.delete(_database.resumePositions)
            ..where((db.$ResumePositionsTable t) => t.videoId.equals(id)))
          .go();
      await (_database.delete(_database.favorites)
            ..where((db.$FavoritesTable t) => t.videoId.equals(id)))
          .go();
      await (_database.delete(_database.history)
            ..where((db.$HistoryTable t) => t.videoId.equals(id)))
          .go();
      await (_database.delete(_database.bookmarks)
            ..where((db.$BookmarksTable t) => t.videoId.equals(id)))
          .go();
      await (_database.delete(_database.notes)
            ..where((db.$NotesTable t) => t.videoId.equals(id)))
          .go();
      await (_database.delete(_database.playlistEntries)
            ..where(
              (db.$PlaylistEntriesTable t) => t.videoId.equals(id),
            ))
          .go();
    });
  }

  @override
  Future<bool> isFavorite(String videoId) => _dao.isFavorite(videoId);

  @override
  Future<void> setFavorite(String videoId, bool favorite) =>
      _dao.setFavorite(videoId, favorite);

  @override
  Future<List<Video>> favorites() async {
    final List<db.Video> rows = await _dao.favoriteVideos();
    return _enrich(rows);
  }

  @override
  Future<List<Video>> recentlyAdded({int limit = 20}) async {
    final List<db.Video> rows = await _dao.recentlyAdded(limit: limit);
    return _enrich(rows);
  }

  @override
  Future<List<Video>> recentlyPlayed({int limit = 20}) async {
    final List<db.Video> rows =
        await _historyDao.recentlyPlayed(limit: limit);
    return _enrich(rows);
  }

  @override
  Future<Map<String, int>> resumePositions() async {
    final List<db.ResumePosition> rows = await _dao.allResumePositions();
    return <String, int>{
      for (final db.ResumePosition row in rows) row.videoId: row.positionMs,
    };
  }

  @override
  Future<int?> resumePositionMs(String videoId) async {
    final db.ResumePosition? row = await _dao.resumePosition(videoId);
    return row?.positionMs;
  }

  @override
  Future<void> saveResumePosition(String videoId, int positionMs) =>
      _dao.saveResumePosition(videoId, positionMs);

  @override
  Future<void> recordPlay(String videoId, int positionMs) async {
    await _dao.recordHistory(
      db.HistoryCompanion.insert(
        id: _uuid.v4(),
        videoId: videoId,
        playedAt: DateTime.now(),
        positionMs: drift.Value<int>(positionMs),
      ),
    );
  }

  @override
  Future<void> clearHistory() async {
    await _dao.clearHistory();
  }
}

class FolderRepositoryImpl implements FolderRepository {
  FolderRepositoryImpl(this._database) : _dao = _database.folderDao;

  final db.AppDatabase _database;
  final db.FolderDao _dao;

  @override
  Stream<List<VideoFolder>> watchAll() {
    return _dao.watchFolders().map(
          (List<db.Folder> rows) =>
              rows.map(folderFromRow).toList(),
        );
  }

  @override
  Future<List<VideoFolder>> all() async {
    final List<db.Folder> rows = await _dao.allFolders();
    return rows.map(folderFromRow).toList();
  }

  @override
  Future<VideoFolder> addFolder(VideoFolder folder) async {
    await _dao.upsertFolder(folderToCompanion(folder));
    return folder;
  }

  @override
  Future<void> removeFolder(String id) async {
    await _dao.deleteFolder(id);
  }

  @override
  Future<void> setHidden(String id, bool hidden) =>
      _dao.setHidden(id, hidden);

  @override
  Future<void> updateCounts(
    String id, {
    required int videoCount,
    required int totalSizeBytes,
    int totalDurationMs = 0,
  }) async {
    await (_database.update(_database.folders)
          ..where((db.$FoldersTable t) => t.id.equals(id)))
        .write(
      db.FoldersCompanion(
        videoCount: drift.Value<int>(videoCount),
        totalSizeBytes: drift.Value<int>(totalSizeBytes),
        totalDurationMs: drift.Value<int>(totalDurationMs),
      ),
    );
  }
}

class PlaylistRepositoryImpl implements PlaylistRepository {
  PlaylistRepositoryImpl(this._database)
      : _dao = _database.playlistDao,
        _videoDao = _database.videoDao;

  final db.AppDatabase _database;
  final db.PlaylistDao _dao;
  final db.VideoDao _videoDao;

  @override
  Stream<List<Playlist>> watchAll() {
    return _dao.watchPlaylists().asyncMap((List<db.Playlist> rows) async {
      final List<Playlist> out = <Playlist>[];
      for (final db.Playlist row in rows) {
        final List<String> ids =
            (await _dao.entries(row.id)).map((e) => e.videoId).toList();
        out.add(playlistFromRow(row, videoIds: ids));
      }
      return out;
    });
  }

  @override
  Future<List<Playlist>> all() async {
    final List<db.Playlist> rows = await _dao.allPlaylists();
    final List<Playlist> out = <Playlist>[];
    for (final db.Playlist row in rows) {
      final List<String> ids =
          (await _dao.entries(row.id)).map((e) => e.videoId).toList();
      out.add(playlistFromRow(row, videoIds: ids));
    }
    return out;
  }

  @override
  Future<Playlist> create(String name) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('error_playlist_name_empty');
    }
    final db.Playlist row = await _dao.createPlaylist(
      db.PlaylistsCompanion.insert(
        id: _uuid.v4(),
        name: trimmed,
        createdAt: DateTime.now(),
      ),
    );
    return playlistFromRow(row);
  }

  @override
  Future<void> rename(String id, String name) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('error_playlist_name_empty');
    }
    await _dao.renamePlaylist(id, trimmed);
  }

  @override
  Future<bool> delete(String id) async {
    final db.Playlist? row = await (_database.select(_database.playlists)
          ..where((db.$PlaylistsTable t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return false;
    if (row.isSmart) return false;
    await _dao.deletePlaylist(id);
    return true;
  }

  @override
  Future<List<String>> entryVideoIds(String playlistId) async {
    final List<db.PlaylistEntry> rows = await _dao.entries(playlistId);
    return rows.map((db.PlaylistEntry e) => e.videoId).toList();
  }

  @override
  Future<void> addVideo(String playlistId, String videoId) =>
      _dao.addEntry(playlistId, videoId);

  @override
  Future<void> removeVideo(String playlistId, String videoId) =>
      _dao.removeEntry(playlistId, videoId);

  @override
  Future<void> reorder(
    String playlistId,
    List<String> videoIdsInOrder,
  ) =>
      _dao.reorderEntries(playlistId, videoIdsInOrder);

  @override
  Future<List<Video>> smartFavorites() async {
    final List<db.Video> rows = await _videoDao.favoriteVideos();
    return rows.map((db.Video r) => videoFromRow(r)).toList();
  }

  @override
  Future<List<Video>> smartUnfinished() async {
    final List<db.Video> all = await _videoDao.allVideos();
    final List<db.ResumePosition> positions = await _database
        .select(_database.resumePositions)
        .get();
    final Map<String, int> byVideo = <String, int>{
      for (final db.ResumePosition p in positions) p.videoId: p.positionMs,
    };
    final List<Video> out = <Video>[];
    for (final db.Video row in all) {
      final int pos = byVideo[row.id] ?? 0;
      if (pos > 0 && pos < row.durationMs) {
        out.add(videoFromRow(row, progressMs: pos));
      }
    }
    return out;
  }
}

class BookmarkRepositoryImpl implements BookmarkRepository {
  BookmarkRepositoryImpl(db.AppDatabase database)
      : _dao = database.bookmarkDao;

  final db.BookmarkDao _dao;

  @override
  Future<List<Bookmark>> bookmarksFor(String videoId) async {
    final List<db.Bookmark> rows = await _dao.bookmarksFor(videoId);
    return rows.map(bookmarkFromRow).toList();
  }

  @override
  Future<Bookmark> addBookmark(
    String videoId,
    int timeMs,
    String note,
  ) async {
    final Bookmark bookmark = Bookmark(
      id: _uuid.v4(),
      videoId: videoId,
      timeMs: timeMs,
      note: note,
    );
    await _dao.addBookmark(
      db.BookmarksCompanion.insert(
        id: bookmark.id,
        videoId: videoId,
        timeMs: timeMs,
        note: drift.Value<String>(note),
      ),
    );
    return bookmark;
  }

  @override
  Future<void> deleteBookmark(String id) => _dao.deleteBookmark(id);

  @override
  Future<List<VideoNote>> notesFor(String videoId) async {
    final List<db.Note> rows = await _dao.notesFor(videoId);
    return rows.map(noteFromRow).toList();
  }

  @override
  Future<VideoNote> addNote(String videoId, int timeMs, String text) async {
    final VideoNote note = VideoNote(
      id: _uuid.v4(),
      videoId: videoId,
      timeMs: timeMs,
      text: text,
    );
    await _dao.addNote(
      db.NotesCompanion.insert(
        id: note.id,
        videoId: videoId,
        timeMs: timeMs,
        content: text,
      ),
    );
    return note;
  }

  @override
  Future<void> deleteNote(String id) => _dao.deleteNote(id);
}

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._database);

  final db.AppDatabase _database;

  @override
  Future<AppSettings> load() async {
    final List<db.Setting> rows =
        await _database.select(_database.settings).get();
    return AppSettings.fromMap(
      <String, String>{for (final db.Setting r in rows) r.key: r.value},
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final Map<String, String> map = settings.toMap();
    await _database.transaction(() async {
      for (final MapEntry<String, String> entry in map.entries) {
        await _database.into(_database.settings).insertOnConflictUpdate(
              db.SettingsCompanion.insert(
                key: entry.key,
                value: entry.value,
                updatedAt: DateTime.now(),
              ),
            );
      }
    });
  }

  @override
  Stream<AppSettings> watch() {
    return _database.select(_database.settings).watch().asyncMap(
      (List<db.Setting> rows) async => AppSettings.fromMap(
        <String, String>{for (final db.Setting r in rows) r.key: r.value},
      ),
    );
  }

  @override
  Future<String?> readRaw(String key) async {
    final db.Setting? row = await (_database.select(_database.settings)
          ..where((db.$SettingsTable t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> writeRaw(String key, String value) async {
    await _database.into(_database.settings).insertOnConflictUpdate(
          db.SettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now(),
          ),
        );
  }

  @override
  Future<void> deleteRaw(String key) async {
    await (_database.delete(_database.settings)
          ..where((db.$SettingsTable t) => t.key.equals(key)))
        .go();
  }
}

class SearchRepositoryImpl implements SearchRepository {
  SearchRepositoryImpl(this._dao);

  final db.VideoDao _dao;

  @override
  Future<List<Video>> search(
    String query, {
    int? minDurationMs,
    int? maxDurationMs,
    int? minSizeBytes,
    int? maxSizeBytes,
    List<String>? formats,
  }) async {
    final List<db.Video> rows = await _dao.allVideos();
    final List<Video> videos =
        rows.map((db.Video r) => videoFromRow(r)).toList();
    return filterVideos(
      videos,
      query,
      minDurationMs: minDurationMs,
      maxDurationMs: maxDurationMs,
      minSizeBytes: minSizeBytes,
      maxSizeBytes: maxSizeBytes,
      formats: formats,
    );
  }
}
