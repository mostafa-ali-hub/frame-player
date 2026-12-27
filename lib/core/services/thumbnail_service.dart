/// Thumbnail service (Dart side).
///
/// Thumbnails are generated natively (MediaMetadataRetriever) on a
/// background thread with bounded concurrency. The native side stores
/// JPEGs in the app cache directory and enforces the cache limit
/// (default 200 MB, sketch page 16) with an LRU eviction by file age.
/// This class only coordinates: request, enforce, clear.
library;

import 'package:frame/core/constants/app_constants.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';

class ThumbnailService {
  ThumbnailService(this._api);

  final ThumbnailApi _api;

  /// Returns a local file path to a cached JPEG thumbnail for [uri],
  /// or null when no frame can be extracted (corrupt/unreadable file).
  Future<String?> thumbnailFor(
    String uri, {
    int timeMs = 1000,
    int maxWidth = 480,
  }) async {
    try {
      final String path = await _api.getThumbnail(uri, timeMs, maxWidth);
      return path.isEmpty ? null : path;
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  /// Current thumbnail cache size in bytes.
  Future<int> cacheSizeBytes() async {
    try {
      return await _api.cacheSizeBytes();
    } on Object {
      return 0;
    }
  }

  /// Clears the whole thumbnail cache (Settings > Storage).
  Future<void> clearCache() async {
    try {
      await _api.clearCache();
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  /// Applies the user's cache limit to the native thumbnail cache.
  Future<void> setCacheLimit(int limitBytes) async {
    try {
      await _api.setCacheLimitBytes(limitBytes);
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  /// Default cache limit from the brief (200 MB, configurable in Settings).
  int get defaultLimitBytes => AppConstants.defaultThumbnailCacheLimitBytes;
}
