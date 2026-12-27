/// Drift table definitions (sketch page 5 — Data Model).
///
/// 11 versioned tables. Identity rule (brief section 11):
/// - Every video has a stable local UUID (`id`) plus its content URI.
/// - Absolute filesystem paths are never used as the primary identity.
/// - Moved/renamed/deleted files are handled gracefully at the
///   repository layer (row kept, marked unavailable, never silently deleted).
library;

import 'package:drift/drift.dart';

/// Indexed video metadata. `uri` is a content URI (SAF) or a file URI.
class Videos extends Table {
  TextColumn get id => text()();
  TextColumn get uri => text().unique()();
  TextColumn get name => text()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// User-selected folders (SAF tree URIs).
class Folders extends Table {
  TextColumn get id => text()();
  TextColumn get uri => text().unique()();
  TextColumn get name => text()();
  IntColumn get videoCount => integer().withDefault(const Constant(0))();
  IntColumn get totalSizeBytes =>
      integer().withDefault(const Constant(0))();
  IntColumn get totalDurationMs =>
      integer().withDefault(const Constant(0))();
  BoolColumn get hidden =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Playback history (one row per play session).
class History extends Table {
  TextColumn get id => text()();
  TextColumn get videoId => text().references(Videos, #id)();
  DateTimeColumn get playedAt => dateTime()();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Resume position — one row per video (videoId is the key).
class ResumePositions extends Table {
  TextColumn get videoId => text().references(Videos, #id)();
  IntColumn get positionMs => integer()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {videoId};
}

/// Favorites.
class Favorites extends Table {
  TextColumn get id => text()();
  TextColumn get videoId => text().references(Videos, #id)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Playlists. `isSmart` marks the built-in smart collections
/// (Favorites, Unfinished) — they cannot be renamed or deleted.
class Playlists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isSmart =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Ordered playlist entries.
class PlaylistEntries extends Table {
  TextColumn get playlistId => text().references(Playlists, #id)();
  TextColumn get videoId => text().references(Videos, #id)();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column<Object>> get primaryKey => {playlistId, videoId};
}

/// Timestamp bookmarks (with an optional short note).
class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get videoId => text().references(Videos, #id)();
  IntColumn get timeMs => integer()();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Timestamp-based learning notes (longer free text).
///
/// The Dart getter is `content` (named `text` in the database) because
/// a getter named `text` would shadow Drift's `text()` column builder
/// and drift_dev cannot parse it.
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get videoId => text().references(Videos, #id)();
  IntColumn get timeMs => integer()();
  TextColumn get content => text().named('text')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Per-video subtitle preferences.
class SubtitlePrefs extends Table {
  TextColumn get videoId => text().references(Videos, #id)();
  TextColumn get track => text().nullable()();
  TextColumn get language => text().nullable()();
  RealColumn get size => real().withDefault(const Constant(1.0))();

  @override
  Set<Column<Object>> get primaryKey => {videoId};
}

/// App settings as a key/value store (theme, language, playback prefs...).
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
