/// Human-readable formatting for durations, file sizes and times.
///
/// All formatting is locale-aware where it matters (durations are always
/// shown as H:MM:SS / M:SS with Western digits, matching the sketch).
library;

/// Formats a [Duration] as `H:MM:SS` or `M:SS`.
String formatDuration(Duration duration) {
  final Duration d = duration.isNegative ? Duration.zero : duration;
  final int hours = d.inHours;
  final int minutes = d.inMinutes.remainder(60);
  final int seconds = d.inSeconds.remainder(60);
  final String mm = minutes.toString().padLeft(2, '0');
  final String ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$minutes:$ss';
}

/// Formats a byte count as `12.4 MB`, `850 KB`, `3.1 GB`, ...
String formatFileSize(int bytes, {bool arabic = false}) {
  const List<String> unitsEn = <String>['B', 'KB', 'MB', 'GB', 'TB'];
  const List<String> unitsAr = <String>[
    'بايت',
    'ك.ب',
    'م.ب',
    'ج.ب',
    'ت.ب',
  ];
  final List<String> units = arabic ? unitsAr : unitsEn;
  double size = bytes.toDouble();
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  final String value = unit == 0
      ? size.toStringAsFixed(0)
      : size.toStringAsFixed(1);
  return '$value ${units[unit]}';
}

/// Formats a video resolution pair as `1920×1080`.
String formatResolution(int? width, int? height) {
  if (width == null || height == null || width <= 0 || height <= 0) {
    return '';
  }
  return '$width×$height';
}

/// Formats a playback speed as `1.25×`.
String formatSpeed(double speed) {
  final String text = speed.toStringAsFixed(2);
  // Strip all trailing zeros (and a dangling decimal point).
  final String trimmed = text.replaceAll(RegExp(r'\.?0+$'), '');
  return '$trimmed×';
}

/// A human label for a SAF tree URI.
///
/// `content://com.android.externalstorage.documents/tree/primary%3AMovies`
/// becomes `ذاكرة الهاتف / Movies`. Returns an empty string when the URI
/// carries nothing a person can read, so callers show no source at all.
String folderSourceLabel(String uri) {
  if (uri.isEmpty) return '';
  String decoded;
  try {
    decoded = Uri.decodeFull(uri);
  } on ArgumentError {
    decoded = uri;
  }
  final int tree = decoded.indexOf('tree/');
  if (tree < 0) return '';
  String documentId = decoded.substring(tree + 5);
  final int slash = documentId.indexOf('/');
  if (slash > 0 && !documentId.substring(0, slash).contains(':')) {
    documentId = documentId.substring(0, slash);
  }
  final List<String> parts = documentId.split(':');
  if (parts.isEmpty) return '';
  final String volume = parts.first;
  final String path = parts.length > 1 ? parts.sublist(1).join(':') : '';
  String volumeLabel;
  if (volume == 'primary' || volume == 'home') {
    volumeLabel = 'ذاكرة الهاتف';
  } else if (RegExp(r'^[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}$').hasMatch(volume)) {
    volumeLabel = 'بطاقة الذاكرة';
  } else {
    return '';
  }
  final String prettyPath = path
      .split('/')
      .where((String segment) => segment.trim().isNotEmpty)
      .join(' / ');
  return prettyPath.isEmpty ? volumeLabel : '$volumeLabel / $prettyPath';
}
