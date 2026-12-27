import 'package:flutter_test/flutter_test.dart';

import 'package:frame/core/player/subtitle_cues.dart';

void main() {
  group('SRT parsing', () {
    test('reads cues with timing and text', () {
      const String raw = '1\n'
          '00:00:01,000 --> 00:00:03,500\n'
          'مرحبا\n'
          '\n'
          '2\n'
          '00:00:04,000 --> 00:00:06,000\n'
          'hello <i>world</i>\n';
      final List<SubtitleCue> cues = parseSubtitles(raw);
      expect(cues.length, 2);
      expect(cues.first.startMs, 1000);
      expect(cues.first.endMs, 3500);
      expect(cues.first.text, 'مرحبا');
      expect(cues.last.text, 'hello world');
    });
  });

  group('WebVTT parsing', () {
    test('accepts dots in timestamps', () {
      const String raw = 'WEBVTT\n\n'
          '00:00:02.500 --> 00:00:05.000\n'
          'line one\nline two\n';
      final List<SubtitleCue> cues = parseSubtitles(raw);
      expect(cues.length, 1);
      expect(cues.first.startMs, 2500);
      expect(cues.first.text, 'line one\nline two');
    });
  });

  group('ASS parsing', () {
    test('reads dialogue lines and strips override tags', () {
      const String raw = '[Events]\n'
          'Format: Layer, Start, End, Style, Name, MarginL, MarginR, '
          'MarginV, Effect, Text\n'
          'Dialogue: 0,0:00:03.00,0:00:05.50,Default,,0,0,0,,'
          '{\\an8}نص عربي\n';
      final List<SubtitleCue> cues = parseSubtitles(raw);
      expect(cues.length, 1);
      expect(cues.first.startMs, 3000);
      expect(cues.first.endMs, 5500);
      expect(cues.first.text, 'نص عربي');
    });
  });

  group('delay', () {
    final List<SubtitleCue> cues = <SubtitleCue>[
      const SubtitleCue(startMs: 1000, endMs: 2000, text: 'a'),
      const SubtitleCue(startMs: 3000, endMs: 4000, text: 'b'),
    ];

    test('no delay picks the cue at the position', () {
      expect(activeCues(cues, 1500, 0).single.text, 'a');
    });

    test('a positive delay shows the cue later', () {
      expect(activeCues(cues, 1200, 500), isEmpty);
      expect(activeCues(cues, 2400, 500).single.text, 'a');
      expect(activeCues(cues, 2600, 500), isEmpty);
    });

    test('a negative delay shows the cue earlier', () {
      expect(activeCues(cues, 600, -500).single.text, 'a');
    });

    test('formats the delay in milliseconds, one unit everywhere', () {
      expect(formatDelay(0), '0 ms');
      expect(formatDelay(350), '+350 ms');
      expect(formatDelay(-350), '-350 ms');
      expect(formatDelay(-1500), '-1500 ms');
    });
  });
}
