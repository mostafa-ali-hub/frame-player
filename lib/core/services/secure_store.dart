/// Encrypted key/value storage (Android Keystore-backed).
///
/// Used only for small sensitive values (lock timestamps, per-video
/// resume encryption keys if a future feature needs them). No user
/// content, no filenames, no history is ever stored here.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStore {
  SecureStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              // flutter_secure_storage 11 uses encrypted
              // SharedPreferences (Keystore-backed) by default on
              // Android; there is no longer an opt-in flag.
            );

  final FlutterSecureStorage _storage;

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  Future<void> delete(String key) => _storage.delete(key: key);

  Future<void> deleteAll() => _storage.deleteAll();
}
