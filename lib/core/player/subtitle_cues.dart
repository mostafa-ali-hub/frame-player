/// Subtitle parsing and timing.
///
/// Frame renders subtitles itself (not Media3's SubtitleView) so that a
/// per-file delay and a second, independent track are possible. This file owns
/// the pure logic: parse SRT / WebVTT / ASS, and pick the cues that are on
/// screen at a given position after a delay.
library;

/// One subtitle line with its timeline, in milliseconds.
class SubtitleCue {
  const SubtitleCue({
    required this.startMs,
    required this.endMs,
    required this.text,
  });

  final int startMs;
  final int endMs;
  final String text;

  bool isVisibleAt(int positionMs) =>
      positionMs >= startMs && positionMs < endMs;
}

/// Cues that should be on screen at [positionMs] with [delayMs] applied.
///
/// A positive delay shows a subtitle later than its timestamp, which is what
/// "subtitle delay" means when audio runs ahead of the text.
List<SubtitleCue> activeCues(
  List<SubtitleCue> cues,
  int positionMs,
  int delayMs,
) {
  if (cues.isEmpty) return const <SubtitleCue>[];
  final int at = positionMs - delayMs;
  final List<SubtitleCue> out = <SubtitleCue>[];
  for (final SubtitleCue cue in cues) {
    if (cue.isVisibleAt(at)) out.add(cue);
  }
  return out;
}

/// Parses a subtitle file, detecting the format from its content.
List<SubtitleCue> parseSubtitles(String raw) {
  final String text = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (text.trim().isEmpty) return const <SubtitleCue>[];
  if (text.contains('[Events]') || text.contains('Dialogue:')) {
    return _parseAss(text);
  }
  if (text.trimLeft().startsWith('WEBVTT')) return _parseSrtLike(text, ',');
  return _parseSrtLike(text, ',');
}

final RegExp _timeLine = RegExp(
  r'(\d{1,2}):(\d{2}):(\d{2})[,.](\d{1,3})\s*-->\s*'
  r'(\d{1,2}):(\d{2}):(\d{2})[,.](\d{1,3})',
);

List<SubtitleCue> _parseSrtLike(String text, String _) {
  final List<SubtitleCue> cues = <SubtitleCue>[];
  final List<String> lines = text.split('\n');
  int i = 0;
  while (i < lines.length) {
    final RegExpMatch? match = _timeLine.firstMatch(lines[i]);
    if (match == null) {
      i++;
      continue;
    }
    final int start = _toMs(match, 1);
    final int end = _toMs(match, 5);
    i++;
    final StringBuffer buffer = StringBuffer();
    while (i < lines.length &&
        lines[i].trim().isNotEmpty &&
        !_timeLine.hasMatch(lines[i])) {
      if (buffer.isNotEmpty) buffer.write('\n');
      buffer.write(_cleanSrtLine(lines[i]));
      i++;
    }
    final String body = buffer.toString().trim();
    if (body.isNotEmpty) {
      cues.add(SubtitleCue(
        startMs: start,
        endMs: end > start ? end : start + 2000,
        text: body,
      ));
    }
  }
  cues.sort((SubtitleCue a, SubtitleCue b) => a.startMs.compareTo(b.startMs));
  return cues;
}

String _cleanSrtLine(String line) {
  return line
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll(RegExp(r'\{[^}]*\}'), '')
      .trim();
}

int _toMs(RegExpMatch match, int group) {
  final int hours = int.parse(match.group(group)!);
  final int minutes = int.parse(match.group(group + 1)!);
  final int seconds = int.parse(match.group(group + 2)!);
  final String fraction = match.group(group + 3)!;
  final int millis = fraction.length == 1
      ? int.parse(fraction) * 100
      : fraction.length == 2
          ? int.parse(fraction) * 10
          : int.parse(fraction);
  return ((hours * 60 + minutes) * 60 + seconds) * 1000 + millis;
}

List<SubtitleCue> _parseAss(String text) {
  final List<SubtitleCue> cues = <SubtitleCue>[];
  final List<String> format = <String>[];
  for (final String line in text.split('\n')) {
    final String trimmed = line.trim();
    if (trimmed.toLowerCase().startsWith('format:') &&
        trimmed.toLowerCase().contains('start')) {
      format
        ..clear()
        ..addAll(trimmed
            .substring(trimmed.indexOf(':') + 1)
            .split(',')
            .map((String s) => s.trim().toLowerCase()));
      continue;
    }
    if (!trimmed.toLowerCase().startsWith('dialogue:')) continue;
    final List<String> parts =
        trimmed.substring(trimmed.indexOf(':') + 1).split(',');
    int startIndex = format.indexOf('start');
    int endIndex = format.indexOf('end');
    int textIndex = format.indexOf('text');
    if (startIndex < 0 || endIndex < 0 || textIndex < 0) {
      startIndex = 1;
      endIndex = 2;
      textIndex = 9;
    }
    if (parts.length <= textIndex) continue;
    final int start = _assTime(parts[startIndex]);
    final int end = _assTime(parts[endIndex]);
    final String body = _cleanSrtLine(
      parts.sublist(textIndex).join(',').replaceAll(r'\N', '\n'),
    );
    if (body.isEmpty) continue;
    cues.add(SubtitleCue(
      startMs: start,
      endMs: end > start ? end : start + 2000,
      text: body,
    ));
  }
  cues.sort((SubtitleCue a, SubtitleCue b) => a.startMs.compareTo(b.startMs));
  return cues;
}

int _assTime(String value) {
  final List<String> parts = value.trim().split(':');
  if (parts.length < 3) return 0;
  final double seconds = double.tryParse(parts[2].trim()) ?? 0;
  return ((int.tryParse(parts[0].trim()) ?? 0) * 3600 +
          (int.tryParse(parts[1].trim()) ?? 0) * 60) *
          1000 +
      (seconds * 1000).round();
}

/// Formats a delay for the sheet: one unit everywhere, milliseconds, Latin
/// digits, with an explicit sign.
String formatDelay(int delayMs) {
  final String sign = delayMs > 0 ? '+' : (delayMs < 0 ? '-' : '');
  return '$sign${delayMs.abs()} ms';
}
