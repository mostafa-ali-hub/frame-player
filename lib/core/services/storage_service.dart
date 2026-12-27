/// Storage Access Framework service (Dart side).
///
/// Wraps the Pigeon [StorageApi]. All file access goes through SAF:
/// the system picker grants a persistent URI permission, and the app
/// never touches raw filesystem paths or requests broad storage access.
library;

import 'package:uuid/uuid.dart';

import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';

class StorageService {
  StorageService(this._api);

  final StorageApi _api;
  final Uuid _uuid = const Uuid();

  /// Opens the SAF video picker. Returns picked files with metadata.
  Future<List<DocumentInfoMessage>> pickVideoFiles() async {
    try {
      return await _api.pickVideoFiles();
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  /// Opens the SAF folder picker and scans the chosen tree for videos.
  /// Returns null when the user cancels.
  Future<FolderScanResult?> pickFolder() async {
    try {
      return await _api.pickFolder();
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  /// Re-scans a previously granted folder tree.
  Future<List<DocumentInfoMessage>> listVideosInFolder(
    String treeUri,
  ) async {
    try {
      return await _api.listVideosInFolder(treeUri);
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  Future<DocumentInfoMessage?> getDocumentInfo(String uri) async {
    try {
      return await _api.getDocumentInfo(uri);
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  Future<bool> hasPersistedPermission(String uri) async {
    try {
      return await _api.hasPersistedPermission(uri);
    } on Object {
      return false;
    }
  }

  Future<void> releasePermission(String uri) async {
    try {
      await _api.releasePermission(uri);
    } on Object catch (e) {
      throw failureFromException(e);
    }
  }

  /// Converts a picked document into a domain [Video] with a fresh UUID.
  Video toVideo(DocumentInfoMessage doc) {
    return Video(
      id: _uuid.v4(),
      uri: doc.uri,
      name: doc.name,
      duration: Duration(
        milliseconds: doc.durationMs < 0 ? 0 : doc.durationMs,
      ),
      sizeBytes: doc.sizeBytes,
      width: doc.width > 0 ? doc.width : null,
      height: doc.height > 0 ? doc.height : null,
      addedAt: DateTime.now(),
    );
  }
}
