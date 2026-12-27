/// App lock service (biometric + device credential).
///
/// Uses `local_auth` with `biometricOnly: false`, so the system offers
/// the device credential (PIN / pattern / password) as a fallback when
/// biometrics are unavailable or fail — exactly the sketch's requirement
/// (page 16). No biometric data ever leaves the device or this app.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Tracks the last successful unlock so the auto-lock delay can be
/// enforced (immediately / after 1 minute / after 5 minutes).
class AppLockService {
  AppLockService({
    LocalAuthentication? auth,
    FlutterSecureStorage? secureStorage,
  })  : _auth = auth ?? LocalAuthentication(),
        _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              // flutter_secure_storage 11 uses encrypted
              // SharedPreferences (Keystore-backed) by default on
              // Android; there is no longer an opt-in flag.
            );

  final LocalAuthentication _auth;
  final FlutterSecureStorage _secureStorage;

  static const String _lastUnlockKey = 'frame_last_unlock_ms';

  DateTime? _lastUnlock;

  /// Set only when the app has been backgrounded since the last unlock.
  bool _backgroundedSinceUnlock = false;

  /// Whether the device can perform any authentication at all.
  Future<bool> get canAuthenticate async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  /// Whether biometrics are enrolled on the device.
  Future<bool> get canCheckBiometrics async {
    try {
      return await _auth.canCheckBiometrics;
    } on Object {
      return false;
    }
  }

  /// Prompts the user to authenticate. Returns true on success.
  /// Uses the system UI; the app never sees the credential.
  Future<bool> authenticate({required String reason}) async {
    try {
      final bool ok = await _auth.authenticate(
        localizedReason: reason,
        // local_auth 3.x: flat parameters (no AuthenticationOptions).
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok) await _markUnlocked();
      return ok;
    } on Object {
      return false;
    }
  }

  /// True when the app must show the lock screen right now.
  ///
  /// Only after the app has actually been to the background: with the default
  /// delay of 0 ("lock immediately") an unconditional `elapsed >= 0` locked the
  /// app again the instant it was unlocked, so the lock could never be
  /// satisfied and it survived every restart. Foreground time never locks.
  Future<bool> get shouldLock async {
    if (!_backgroundedSinceUnlock) return false;
    final DateTime? last = _lastUnlock ?? await _readLastUnlock();
    if (last == null) return true;
    final int elapsed = DateTime.now().difference(last).inMilliseconds;
    return elapsed >= _autoLockMs;
  }

  /// Forget any pending lock: used when the lock cannot be satisfied.
  void clearPendingLock() {
    _backgroundedSinceUnlock = false;
  }

  int _autoLockMs = 0;

  /// Sets the auto-lock delay (milliseconds) from Settings.
  void setAutoLockDelay(int milliseconds) {
    _autoLockMs = milliseconds;
  }

  Future<void> _markUnlocked() async {
    _lastUnlock = DateTime.now();
    _backgroundedSinceUnlock = false;
    await _secureStorage.write(
      key: _lastUnlockKey,
      value: _lastUnlock!.millisecondsSinceEpoch.toString(),
    );
  }

  Future<DateTime?> _readLastUnlock() async {
    final String? raw = await _secureStorage.read(key: _lastUnlockKey);
    if (raw == null) return null;
    final int? ms = int.tryParse(raw);
    if (ms == null) return null;
    _lastUnlock = DateTime.fromMillisecondsSinceEpoch(ms);
    return _lastUnlock;
  }

  /// Called when the app goes to background (for the auto-lock timer).
  void onAppBackgrounded() {
    // Only a real trip to the background arms the lock. The delay is then
    // measured from the last unlock.
    _backgroundedSinceUnlock = true;
  }
}
