import 'package:flutter_test/flutter_test.dart';
import 'package:frame/core/utils/arabic_normalizer.dart';

void main() {
  group('ArabicNormalizer.normalize', () {
    test('maps alef variants to bare alef', () {
      expect(ArabicNormalizer.normalize('أحمد'), 'احمد');
      expect(ArabicNormalizer.normalize('إلى'), 'الي');
      expect(ArabicNormalizer.normalize('آية'), 'ايه');
    });

    test('maps teh marbuta to heh and alef maksura to yeh', () {
      expect(ArabicNormalizer.normalize('مدرسة'), 'مدرسه');
      expect(ArabicNormalizer.normalize('موسى'), 'موسي');
    });

    test('maps waw-hamza and yeh-hamza', () {
      expect(ArabicNormalizer.normalize('مؤمن'), 'مومن');
      expect(ArabicNormalizer.normalize('قارئ'), 'قاري');
    });

    test('strips diacritics and tatweel', () {
      expect(ArabicNormalizer.normalize('الْكِتَاب'), 'الكتاب');
      expect(ArabicNormalizer.normalize('مــرحبا'), 'مرحبا');
    });

    test('converts Arabic-Indic digits to Western digits', () {
      expect(ArabicNormalizer.normalize('الجزء ١٢'), 'الجزء 12');
    });

    test('lowercases Latin and trims', () {
      expect(ArabicNormalizer.normalize('  Hello WORLD  '), 'hello world');
    });

    test('empty input stays empty', () {
      expect(ArabicNormalizer.normalize(''), '');
    });
  });

  group('ArabicNormalizer.matches', () {
    test('finds a normalized query inside a name', () {
      expect(ArabicNormalizer.matches('احمد', 'فيديو أحمد.mp4'), isTrue);
      expect(ArabicNormalizer.matches('مدرسه', 'مدرسة اللغة'), isTrue);
      expect(ArabicNormalizer.matches('xyz', 'فيديو أحمد.mp4'), isFalse);
    });
  });
}
