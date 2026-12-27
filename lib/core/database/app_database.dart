/// Frame local database (Drift + SQLite).
///
/// Schema version 1. Migrations are written from the beginning:
/// every future schema change gets a numbered `onUpgrade` step plus a
/// migration test (see test/database/migration_test.dart). Backward
/// compatibility is preserved — updates never wipe local data.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'package:frame/core/database/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Videos,
    Folders,
    History,
    ResumePositions,
    Favorites,
    Playlists,
    PlaylistEntries,
    Bookmarks,
    Notes,
    SubtitlePrefs,
    Settings,
  ],
  daos: <Type>[VideoDao, FolderDao, HistoryDao, PlaylistDao, BookmarkDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexes(m);
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // v1 is the first shipped schema. Future versions add their
          // numbered step here, e.g.:
          if (from < 2) {
            await m.addColumn(folders, folders.totalDurationMs);
          }
          // Migration tests must cover every step (see
          // test/database/migration_test.dart).
          await m.createAll();
          await _createIndexes(m);
        },
        beforeOpen: (OpeningDetails details) async {
          // Foreign keys on: playlist entries and history rows are
          // cleaned up explicitly by the repositories, never by cascade.
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Future<void> _createIndexes(Migrator m) async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_videos_uri ON videos (uri);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_history_video ON history (video_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_history_played ON history (played_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_favorites_video ON favorites (video_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_playlist_entries_order '
      'ON playlist_entries (playlist_id, sort_order);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_bookmarks_video_time '
      'ON bookmarks (video_id, time_ms);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_notes_video_time '
      'ON notes (video_id, time_ms);',
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final File file = File('${dir.path}/frame.sqlite');
    return NativeDatabase(file);
  });
}

@DriftAccessor(tables: <Type>[Videos, Favorites, History, ResumePositions])
class VideoDao extends DatabaseAccessor<AppDatabase> with _$VideoDaoMixin {
  VideoDao(super.db);

  Future<List<Video>> allVideos() =>
      (select(videos)..orderBy([
            (Videos t) => OrderingTerm.desc(t.addedAt),
          ]))
          .get();

  Future<Video?> videoById(String id) =>
      (select(videos)..where((Videos t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<Video?> videoByUri(String uri) =>
      (select(videos)..where((Videos t) => t.uri.equals(uri)))
          .getSingleOrNull();

  Future<List<Video>> videosByIds(List<String> ids) =>
      (select(videos)..where((Videos t) => t.id.isIn(ids))).get();

  Future<List<Video>> recentlyAdded({int limit = 20}) =>
      (select(videos)
            ..orderBy([
              (Videos t) => OrderingTerm.desc(t.addedAt),
            ])
            ..limit(limit))
          .get();

  Stream<List<Video>> watchAllVideos() =>
      (select(videos)..orderBy([
            (Videos t) => OrderingTerm.desc(t.addedAt),
          ]))
          .watch();

  Future<void> upsertVideo(VideosCompanion entry) =>
      into(videos).insertOnConflictUpdate(entry);

  Future<int> deleteVideo(String id) =>
      (delete(videos)..where((Videos t) => t.id.equals(id))).go();

  Future<bool> isFavorite(String videoId) async {
    final Favorite? row = await (select(favorites)
          ..where((Favorites t) => t.videoId.equals(videoId)))
        .getSingleOrNull();
    return row != null;
  }

  Future<void> setFavorite(String videoId, bool favorite) async {
    if (favorite) {
      await into(favorites).insertOnConflictUpdate(
        FavoritesCompanion.insert(
          id: 'fav_$videoId',
          videoId: videoId,
          createdAt: DateTime.now(),
        ),
      );
    } else {
      await (delete(favorites)
            ..where((Favorites t) => t.videoId.equals(videoId)))
          .go();
    }
  }

  Future<List<Video>> favoriteVideos() async {
    final List<Favorite> favs =
        await (select(favorites)
              ..orderBy([
                (Favorites t) => OrderingTerm.desc(t.createdAt),
              ]))
            .get();
    if (favs.isEmpty) return <Video>[];
    return videosByIds(
      favs.map((Favorite f) => f.videoId).toList(),
    );
  }

  Future<void> recordHistory(HistoryCompanion entry) =>
      into(history).insert(entry);

  Future<List<HistoryData>> recentHistory({int limit = 20}) =>
      (select(history)
            ..orderBy([
              (History t) => OrderingTerm.desc(t.playedAt),
            ])
            ..limit(limit))
          .get();

  Future<List<ResumePosition>> allResumePositions() =>
      select(resumePositions).get();

  Future<ResumePosition?> resumePosition(String videoId) =>
      (select(resumePositions)
            ..where((ResumePositions t) => t.videoId.equals(videoId)))
          .getSingleOrNull();

  Future<void> saveResumePosition(
    String videoId,
    int positionMs,
  ) =>
      into(resumePositions).insertOnConflictUpdate(
        ResumePositionsCompanion.insert(
          videoId: videoId,
          positionMs: positionMs,
          updatedAt: DateTime.now(),
        ),
      );

  Future<void> clearHistory() => delete(history).go();
}

@DriftAccessor(tables: <Type>[Folders, Videos])
class FolderDao extends DatabaseAccessor<AppDatabase> with _$FolderDaoMixin {
  FolderDao(super.db);

  Future<List<Folder>> allFolders() =>
      (select(folders)..orderBy([
            (Folders t) => OrderingTerm.asc(t.name),
          ]))
          .get();

  Stream<List<Folder>> watchFolders() =>
      (select(folders)..orderBy([
            (Folders t) => OrderingTerm.asc(t.name),
          ]))
          .watch();

  Future<void> upsertFolder(FoldersCompanion entry) =>
      into(folders).insertOnConflictUpdate(entry);

  Future<int> deleteFolder(String id) =>
      (delete(folders)..where((Folders t) => t.id.equals(id))).go();

  Future<void> setHidden(String id, bool hidden) async {
    await (update(folders)..where((Folders t) => t.id.equals(id))).write(
      FoldersCompanion(hidden: Value<bool>(hidden)),
    );
  }
}

@DriftAccessor(tables: <Type>[History, Videos])
class HistoryDao extends DatabaseAccessor<AppDatabase> with _$HistoryDaoMixin {
  HistoryDao(super.db);

  Future<List<Video>> recentlyPlayed({int limit = 20}) async {
    final List<HistoryData> rows = await (select(history)
          ..orderBy([
            (History t) => OrderingTerm.desc(t.playedAt),
          ])
          ..limit(limit))
        .get();
    final List<String> ids = <String>{
      for (final HistoryData r in rows) r.videoId,
    }.toList();
    if (ids.isEmpty) return <Video>[];
    final List<Video> found = await (select(videos)
          ..where((Videos t) => t.id.isIn(ids)))
        .get();
    final Map<String, Video> byId = <String, Video>{
      for (final Video v in found) v.id: v,
    };
    return <Video>[
      for (final String id in ids)
        if (byId.containsKey(id)) byId[id]!,
    ];
  }
}

@DriftAccessor(tables: <Type>[Playlists, PlaylistEntries, Videos])
class PlaylistDao extends DatabaseAccessor<AppDatabase>
    with _$PlaylistDaoMixin {
  PlaylistDao(super.db);

  Future<List<Playlist>> allPlaylists() =>
      (select(playlists)..orderBy([
            (Playlists t) => OrderingTerm.asc(t.createdAt),
          ]))
          .get();

  Stream<List<Playlist>> watchPlaylists() =>
      (select(playlists)..orderBy([
            (Playlists t) => OrderingTerm.asc(t.createdAt),
          ]))
          .watch();

  Future<Playlist> createPlaylist(PlaylistsCompanion entry) async {
    await into(playlists).insert(entry);
    return (select(playlists)
          ..where((Playlists t) => t.id.equals(entry.id.value)))
        .getSingle();
  }

  Future<void> renamePlaylist(String id, String name) async {
    await (update(playlists)..where((Playlists t) => t.id.equals(id)))
        .write(PlaylistsCompanion(name: Value<String>(name)));
  }

  Future<int> deletePlaylist(String id) async {
    await (delete(playlistEntries)
          ..where((PlaylistEntries t) => t.playlistId.equals(id)))
        .go();
    return (delete(playlists)..where((Playlists t) => t.id.equals(id)))
        .go();
  }

  Future<List<PlaylistEntry>> entries(String playlistId) =>
      (select(playlistEntries)
            ..where((PlaylistEntries t) =>
                t.playlistId.equals(playlistId))
            ..orderBy([
              (PlaylistEntries t) => OrderingTerm.asc(t.sortOrder),
            ]))
          .get();

  Future<void> addEntry(
    String playlistId,
    String videoId,
  ) async {
    final List<PlaylistEntry> existing = await entries(playlistId);
    final int nextOrder = existing.isEmpty
        ? 0
        : existing
                .map((PlaylistEntry e) => e.sortOrder)
                .reduce((int a, int b) => a > b ? a : b) +
            1;
    await into(playlistEntries).insertOnConflictUpdate(
      PlaylistEntriesCompanion.insert(
        playlistId: playlistId,
        videoId: videoId,
        sortOrder: nextOrder,
      ),
    );
  }

  Future<void> removeEntry(String playlistId, String videoId) =>
      (delete(playlistEntries)
            ..where(
              (PlaylistEntries t) =>
                  t.playlistId.equals(playlistId) &
                  t.videoId.equals(videoId),
            ))
          .go();

  /// Reorders entries by writing the new order in one transaction.
  Future<void> reorderEntries(
    String playlistId,
    List<String> videoIdsInOrder,
  ) async {
    await transaction(() async {
      for (int i = 0; i < videoIdsInOrder.length; i++) {
        await (update(playlistEntries)
              ..where(
                (PlaylistEntries t) =>
                    t.playlistId.equals(playlistId) &
                    t.videoId.equals(videoIdsInOrder[i]),
              ))
            .write(
          PlaylistEntriesCompanion(sortOrder: Value<int>(i)),
        );
      }
    });
  }
}

@DriftAccessor(tables: <Type>[Bookmarks, Notes])
class BookmarkDao extends DatabaseAccessor<AppDatabase>
    with _$BookmarkDaoMixin {
  BookmarkDao(super.db);

  Future<List<Bookmark>> bookmarksFor(String videoId) =>
      (select(bookmarks)
            ..where((Bookmarks t) => t.videoId.equals(videoId))
            ..orderBy([
              (Bookmarks t) => OrderingTerm.asc(t.timeMs),
            ]))
          .get();

  Future<void> addBookmark(BookmarksCompanion entry) =>
      into(bookmarks).insert(entry);

  Future<int> deleteBookmark(String id) =>
      (delete(bookmarks)..where((Bookmarks t) => t.id.equals(id))).go();

  Future<List<Note>> notesFor(String videoId) =>
      (select(notes)
            ..where((Notes t) => t.videoId.equals(videoId))
            ..orderBy([
              (Notes t) => OrderingTerm.asc(t.timeMs),
            ]))
          .get();

  Future<void> addNote(NotesCompanion entry) =>
      into(notes).insert(entry);

  Future<int> deleteNote(String id) =>
      (delete(notes)..where((Notes t) => t.id.equals(id))).go();
}
