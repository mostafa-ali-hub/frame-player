import 'package:flutter_test/flutter_test.dart';
import 'package:frame/core/utils/format.dart';

void main() {
  group('formatDuration', () {
    test('zero', () => expect(formatDuration(Duration.zero), '0:00'));
    test('seconds', () => expect(formatDuration(const Duration(seconds: 5)), '0:05'));
    test('minutes', () => expect(formatDuration(const Duration(seconds: 65)), '1:05'));
    test('hours', () => expect(formatDuration(const Duration(seconds: 3661)), '1:01:01'));
    test('negative clamps to zero', () {
      expect(formatDuration(const Duration(seconds: -30)), '0:00');
    });
  });

  group('formatFileSize', () {
    test('bytes', () => expect(formatFileSize(850), '850 B'));
    test('kilobytes', () => expect(formatFileSize(1536), '1.5 KB'));
    test('megabytes', () => expect(formatFileSize(12 * 1024 * 1024 + 419430), '12.4 MB'));
    test('gigabytes', () => expect(formatFileSize(3 * 1024 * 1024 * 1024), '3.0 GB'));
  });

  group('formatResolution', () {
    test('pair', () => expect(formatResolution(1920, 1080), '1920×1080'));
    test('null returns empty', () => expect(formatResolution(null, 1080), ''));
    test('zero returns empty', () => expect(formatResolution(0, 1080), ''));
  });

  group('formatSpeed', () {
    test('1.0', () => expect(formatSpeed(1.0), '1×'));
    test('1.25', () => expect(formatSpeed(1.25), '1.25×'));
    test('1.5', () => expect(formatSpeed(1.5), '1.5×'));
    test('0.5', () => expect(formatSpeed(0.5), '0.5×'));
  });
}
