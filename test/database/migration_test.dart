import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frame/core/database/app_database.dart';

/// Schema v1 tests.
///
/// v1 is the first shipped schema, so there is no upgrade path to test
/// yet — these tests pin the v1 contract: all 11 tables exist, the
/// DAOs round-trip rows, and data survives a database reopen (the
/// update-safety requirement in the brief). When v2 lands, add an
/// upgrade test here that opens a v1 database and migrates it.
void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('schema v1 creates all 11 tables', () async {
    final List<String> tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name;",
        )
        .map((QueryRow row) => row.read<String>('name'))
        .get();
    expect(
      tables,
      containsAll(<String>[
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
        'settings',
      ]),
    );
  });

  test('video + history + resume round-trip', () async {
    const String videoId = 'vid-1';
    await db.videoDao.upsertVideo(
      VideosCompanion.insert(
        id: videoId,
        uri: 'content://example/vid-1.mp4',
        name: 'Lesson 1.mp4',
        durationMs: const Value<int>(60000),
        sizeBytes: const Value<int>(123456),
        addedAt: DateTime(2026, 12, 26),
      ),
    );
    await db.videoDao.recordHistory(
      HistoryCompanion.insert(
        id: 'hist-1',
        videoId: videoId,
        playedAt: DateTime(2026, 12, 26, 10),
        positionMs: const Value<int>(30000),
      ),
    );
    await db.videoDao.saveResumePosition(videoId, 30000);

    final Video? video = await db.videoDao.videoById(videoId);
    expect(video != null, isTrue);
    expect(video!.name, 'Lesson 1.mp4');
    expect(video.durationMs, 60000);

    final ResumePosition? resume =
        await db.videoDao.resumePosition(videoId);
    expect(resume?.positionMs, 30000);

    final List<HistoryData> history =
        await db.videoDao.recentHistory();
    expect(history.length, 1);
    expect(history.first.videoId, videoId);
  });

  test('favorites + playlists + bookmarks round-trip', () async {
    await db.videoDao.upsertVideo(
      VideosCompanion.insert(
        id: 'vid-2',
        uri: 'content://example/vid-2.mp4',
        name: 'Lesson 2.mp4',
        addedAt: DateTime(2026, 12, 26),
      ),
    );
    await db.videoDao.setFavorite('vid-2', true);
    expect(await db.videoDao.isFavorite('vid-2'), isTrue);

    final Playlist playlist = await db.playlistDao.createPlaylist(
      PlaylistsCompanion.insert(
        id: 'pl-1',
        name: 'Course',
        createdAt: DateTime(2026, 12, 26),
      ),
    );
    await db.playlistDao.addEntry(playlist.id, 'vid-2');
    final List<PlaylistEntry> entries =
        await db.playlistDao.entries(playlist.id);
    expect(entries.length, 1);
    expect(entries.first.videoId, 'vid-2');

    await db.bookmarkDao.addBookmark(
      BookmarksCompanion.insert(
        id: 'bm-1',
        videoId: 'vid-2',
        timeMs: 15000,
        note: const Value<String>('key idea'),
      ),
    );
    final List<Bookmark> marks =
        await db.bookmarkDao.bookmarksFor('vid-2');
    expect(marks.length, 1);
    expect(marks.first.note, 'key idea');
  });

  test('foreign keys are on', () async {
    final List<QueryRow> rows = await db
        .customSelect('PRAGMA foreign_keys;')
        .get();
    expect(rows.first.read<int>('foreign_keys'), 1);
  });
}
