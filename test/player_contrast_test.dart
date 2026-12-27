// The player chrome is one palette now: bare white glyphs straight on the
// frame, no scrim and no discs, exactly like the reference player. These tests
// pin the properties that decision leaves us able to guarantee, and record the
// one it cannot: contrast over a bright frame.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:frame/core/design/player_tokens.dart';

double _linear(double channel) => channel <= 0.04045
    ? channel / 12.92
    : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

/// Relative luminance of an opaque sRGB colour.
double luminance(Color color) {
  final double r = _linear((color.r * 255).round() / 255);
  final double g = _linear((color.g * 255).round() / 255);
  final double b = _linear((color.b * 255).round() / 255);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double contrast(double a, double b) {
  final double hi = math.max(a, b);
  final double lo = math.min(a, b);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('there is no scrim and no disc left in the player palette', () {
    for (final PlayerPalette palette in <PlayerPalette>[
      PlayerPalette.light,
      PlayerPalette.dark,
    ]) {
      expect(palette.scrim.a, 0, reason: 'the chrome sits on the frame');
      expect(palette.discFill.a, 0, reason: 'no disc behind the play glyph');
      expect(palette.discBorder.a, 0, reason: 'no ring either');
      expect(palette.topLift.a, 0);
      for (final Color stop in palette.bottomGradient) {
        expect(stop.a, 0, reason: 'no strip behind the bottom row');
      }
    }
  });

  test('both themes use the same chrome', () {
    expect(PlayerPalette.dark.foreground, PlayerPalette.light.foreground);
    expect(PlayerPalette.dark.trackInactive, PlayerPalette.light.trackInactive);
    expect(PlayerPalette.dark.discGlyph, PlayerPalette.light.discGlyph);
  });

  test('white glyphs hold 4.5:1 on any frame up to luminance 0.18', () {
    // White on a bare frame: the ratio falls as the frame gets brighter. This
    // is the darkest range where the reference layout still clears text
    // contrast; above it the design relies on the glyph shadow, which is the
    // reference player's own behaviour.
    for (double frame = 0; frame <= 0.18; frame += 0.01) {
      final double ratio =
          contrast(luminance(const Color(0xFFFFFFFF)), frame);
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: 'white at frame luminance ${frame.toStringAsFixed(2)} only '
            'reaches ${ratio.toStringAsFixed(2)}:1',
      );
    }
  });

  test('over a bright frame white chrome drops below 4.5:1 by design', () {
    final double ratio = contrast(luminance(const Color(0xFFFFFFFF)), 0.8);
    expect(ratio, lessThan(1.5));
  });

  test('every glyph carries the control shadow that keeps it legible', () {
    expect(PlayerColors.controlShadows, isNotEmpty);
    for (final Shadow shadow in PlayerColors.controlShadows) {
      expect(shadow.color.a, greaterThan(0.3));
    }
  });
}
