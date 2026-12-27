// The lock used to lock itself the instant it was unlocked, because the default
// auto-lock delay is 0 and `elapsed >= 0` is always true. Foreground time must
// never lock.
import 'package:flutter_test/flutter_test.dart';

import 'package:frame/core/services/app_lock_service.dart';

void main() {
  test('a fresh app in the foreground does not lock', () async {
    final AppLockService service = AppLockService();
    // No secure-storage read is even attempted here: with no trip to the
    // background the answer is a plain no.
    expect(await service.shouldLock, isFalse);
  });

  test('clearing a pending lock leaves the app open', () async {
    final AppLockService service = AppLockService();
    service.onAppBackgrounded();
    service.clearPendingLock();
    expect(await service.shouldLock, isFalse);
  });
}
