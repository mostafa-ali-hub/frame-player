/// Arabic text normalization for local search (sketch page 11).
///
/// Normalizes alef variants, teh marbuta, alef maksura and Arabic-Indic
/// digits so that a query matches filenames regardless of common
/// spelling variants. Also strips diacritics (tashkeel) and tatweel.
library;

class ArabicNormalizer {
  ArabicNormalizer._();

  static final RegExp _diacritics = RegExp(
    r'[\u064B-\u0652\u0640\u0670]',
  );

  static final RegExp _arabicIndicDigits = RegExp(r'[٠-٩]');

  static const Map<String, String> _digitMap = <String, String>{
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
  };

  /// Normalizes [input] for search comparison.
  ///
  /// - أ / إ / آ / ٱ -> ا
  /// - ة -> ه
  /// - ى -> ي
  /// - ك (Arabic kaf) -> ك (keeps Arabic kaf; Persian/Urdu kaf U+06A9 -> U+0643)
  /// - ؤ -> و, ئ -> ي
  /// - removes diacritics and tatweel
  /// - Arabic-Indic digits -> Western digits
  /// - lowercases Latin text and trims
  static String normalize(String input) {
    var out = input.replaceAll(_diacritics, '');
    out = out
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('\u06A9', 'ك');
    out = out.replaceAllMapped(
      _arabicIndicDigits,
      (Match m) => _digitMap[m.group(0)] ?? m.group(0)!,
    );
    return out.toLowerCase().trim();
  }

  /// Returns true when [query] matches [text] after normalization.
  static bool matches(String query, String text) {
    final String q = normalize(query);
    if (q.isEmpty) return true;
    return normalize(text).contains(q);
  }
}
