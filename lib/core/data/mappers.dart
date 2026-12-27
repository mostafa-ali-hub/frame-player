/// Maps Drift rows to domain entities and back.
library;

import 'package:drift/drift.dart';

import 'package:frame/core/database/app_database.dart' as db;
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/utils/arabic_normalizer.dart';

Video videoFromRow(db.Video row, {int progressMs = 0, bool favorite = false}) {
  return Video(
    id: row.id,
    uri: row.uri,
    name: row.name,
    duration: Duration(milliseconds: row.durationMs),
    sizeBytes: row.sizeBytes,
    width: row.width,
    height: row.height,
    addedAt: row.addedAt,
    progressMs: progressMs,
    isFavorite: favorite,
  );
}

db.VideosCompanion videoToCompanion(Video video) {
  return db.VideosCompanion.insert(
    id: video.id,
    uri: video.uri,
    name: video.name,
    durationMs: Value<int>(video.duration.inMilliseconds),
    sizeBytes: Value<int>(video.sizeBytes),
    width: Value<int?>(video.width),
    height: Value<int?>(video.height),
    addedAt: video.addedAt,
  );
}

VideoFolder folderFromRow(db.Folder row) {
  return VideoFolder(
    id: row.id,
    uri: row.uri,
    name: row.name,
    videoCount: row.videoCount,
    totalSizeBytes: row.totalSizeBytes,
    totalDurationMs: row.totalDurationMs,
    hidden: row.hidden,
  );
}

db.FoldersCompanion folderToCompanion(VideoFolder folder) {
  return db.FoldersCompanion.insert(
    id: folder.id,
    uri: folder.uri,
    name: folder.name,
    videoCount: Value<int>(folder.videoCount),
    totalSizeBytes: Value<int>(folder.totalSizeBytes),
    totalDurationMs: Value<int>(folder.totalDurationMs),
    hidden: Value<bool>(folder.hidden),
  );
}

Playlist playlistFromRow(db.Playlist row, {List<String> videoIds = const <String>[]}) {
  return Playlist(
    id: row.id,
    name: row.name,
    createdAt: row.createdAt,
    isSmart: row.isSmart,
    videoIds: videoIds,
  );
}

Bookmark bookmarkFromRow(db.Bookmark row) {
  return Bookmark(
    id: row.id,
    videoId: row.videoId,
    timeMs: row.timeMs,
    note: row.note,
  );
}

VideoNote noteFromRow(db.Note row) {
  return VideoNote(
    id: row.id,
    videoId: row.videoId,
    timeMs: row.timeMs,
    text: row.content,
  );
}

HistoryEntry historyFromRow(db.HistoryData row) {
  return HistoryEntry(
    id: row.id,
    videoId: row.videoId,
    playedAt: row.playedAt,
    positionMs: row.positionMs,
  );
}

/// Throws [UnresolvableUriException] when a stored URI cannot be opened.
/// Repositories catch this and mark the video unavailable instead of
/// crashing the library.
void requireResolvableUri(String uri) {
  if (uri.isEmpty) throw UnresolvableUriException(uri);
}

/// Filters [videos] by a normalized search query and optional filters.
/// Pure function — unit tested.
List<Video> filterVideos(
  List<Video> videos,
  String query, {
  int? minDurationMs,
  int? maxDurationMs,
  int? minSizeBytes,
  int? maxSizeBytes,
  List<String>? formats,
}) {
  final String normalizedQuery = ArabicNormalizer.normalize(query);
  return videos.where((Video video) {
    if (normalizedQuery.isNotEmpty &&
        !ArabicNormalizer.matches(normalizedQuery, video.name)) {
      return false;
    }
    final int durationMs = video.duration.inMilliseconds;
    if (minDurationMs != null && durationMs < minDurationMs) return false;
    if (maxDurationMs != null && durationMs > maxDurationMs) return false;
    if (minSizeBytes != null && video.sizeBytes < minSizeBytes) {
      return false;
    }
    if (maxSizeBytes != null && video.sizeBytes > maxSizeBytes) {
      return false;
    }
    if (formats != null &&
        formats.isNotEmpty &&
        !formats.contains(video.extension)) {
      return false;
    }
    return true;
  }).toList();
}
