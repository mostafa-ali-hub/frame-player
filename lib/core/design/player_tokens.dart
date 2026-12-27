/// Design tokens for the player screen.
///
/// Every value the player draws with lives here. Feature files are not allowed
/// raw numbers or raw colours: if a value is missing, it belongs in this file.
library;

import 'package:flutter/material.dart';

/// Colours of the player surface. Neutral by design: white on black, no accent
/// colour anywhere in the player.
abstract final class PlayerColors {
  /// One scrim for every surface: black at 60%.
  static const Color scrim = Color(0x99000000);

  static const Color onScrim = Color(0xFFFFFFFF);

  /// Secondary text (duration, sheet trailing labels).
  static const Color onScrimSecondary = Color(0xCCFFFFFF);

  /// Seek track before the playhead. 55% white composites to about #C0C0C0
  /// over the scrim on a bright frame, which clears 3:1 against it.
  static const Color trackInactive = Color(0x8CFFFFFF);

  /// Buffered portion of the track.
  static const Color trackBuffered = Color(0xB3FFFFFF);

  /// Played portion and the thumb.
  static const Color trackActive = Color(0xFFFFFFFF);

  /// A-B repeat markers and the range fill.
  static const Color rangeMarker = Color(0xFFFFFFFF);
  static const Color rangeFill = Color(0x66FFFFFF);

  static const Color sheetSurface = Color(0xFF16181B);
  static const Color sheetDivider = Color(0x1FFFFFFF);

  /// The soft shadow under every control glyph and label. With no scrim over
  /// the video this is what keeps a white icon readable on a busy frame, the
  /// way VLC and Just Player do it.
  static const List<Shadow> controlShadows = <Shadow>[
    Shadow(color: Color(0xB3000000), blurRadius: 6, offset: Offset(0, 1)),
    Shadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 2)),
  ];

  /// The only gradient in the player: a short fade behind the bottom strip so
  /// the seek bar and the icon row sit on something, without dimming the frame.
  static const Color bottomStripTopDark = Color(0x00000000);
  static const Color bottomStripBottomDark = Color(0x8C000000);
  static const Color bottomStripTopLight = Color(0x00FFFFFF);
  static const Color bottomStripBottomLight = Color(0x66FFFFFF);
  static const Color topLiftDark = Color(0x99000000);
  static const Color topLiftLight = Color(0xCCFFFFFF);

  /// Play/pause disc: white on black, black glyph.
  static const Color transportPrimaryBackground = Color(0xFFFFFFFF);
  static const Color transportPrimaryForeground = Color(0xFF000000);

  /// Secondary transport buttons: a filled disc that still reads on a dark
  /// frame. The scrim alone is invisible over black video, which is why the
  /// skip buttons looked like bare icons in the build.
  static const Color transportSecondaryBackground = Color(0x29FFFFFF);
}

/// Sizes and spacing.
abstract final class PlayerSizes {
  static const double touchMin = 48;
  static const double transportPrimary = 64;
  static const double transportGlyph = 24;
  static const double transportTarget = 48;
  static const double transportGap = 16;
  static const double transportSecondary = 56;
  static const double icon = 18;
  static const double iconLarge = 20;
  static const double iconSmall = 20;

  static const double seekTrack = 2;
  static const double seekThumb = 6;
  static const double seekStrip = 48;

  static const double topBarPortrait = 56;
  static const double topBarLandscape = 52;

  static const double sheetRadius = 20;
  static const double sheetHandleWidth = 36;
  static const double sheetHandleHeight = 4;
  static const double chipRadius = 24;
  static const double chipMinWidth = 64;
  static const double delayValueWidth = 76;

  static const double gapXs = 4;
  static const double gapS = 8;
  static const double gapM = 12;
  static const double gapL = 16;
  static const double gapXl = 24;
  static const double gapXxl = 32;
}

/// Type scale for the player.
abstract final class PlayerType {
  static const double title = 16;
  static const double time = 13;
  static const double gestureReadout = 36;
  static const double sheetRow = 15;
  static const double chip = 14;
  static const double gestureSub = 14;
}

/// Motion.
abstract final class PlayerMotion {
  /// Controls hide 3500 ms after the last interaction...
  static const Duration autoHide = Duration(milliseconds: 3500);

  /// ...with a 500 ms fade.
  static const Duration autoHideFade = Duration(milliseconds: 500);

  /// The opacity the controls fade to before they leave the tree.
  static const double hiddenOpacity = 0;
}


/// The control palette for one band of the screen, chosen from what is behind
/// it so the foreground always clears 4.5:1.
///
/// The rule is arithmetic, not taste:
/// - white text (luminance 1.0) needs the composited background at or below
///   0.183 for 4.5:1. With a 60% black scrim that holds for any frame up to
///   0.458 luminance.
/// - near-black text (0.006) needs the composited background at or above 0.22,
///   which any frame brighter than 0.458 already is, so bright footage needs no
///   dark scrim at all; a light 20% white wash keeps a busy bright frame calm.
class PlayerPalette {
  const PlayerPalette({
    required this.foreground,
    required this.secondaryForeground,
    required this.scrim,
    required this.trackInactive,
    required this.trackBuffered,
    required this.disc,
    required this.discFill,
    required this.discGlyph,
    required this.discBorder,
    required this.topLift,
    required this.bottomGradient,
    required this.shadows,
  });

  /// Next Player's playback chrome: bare white glyphs on the frame, no scrim
  /// and no discs. Identical in both themes, by request: the player looks the
  /// same whatever the app theme is.
  static const PlayerPalette _whitePalette = PlayerPalette(
    foreground: Color(0xFFFFFFFF),
    secondaryForeground: Color(0xE6FFFFFF),
    scrim: Color(0x00000000),
    trackInactive: Color(0x59FFFFFF),
    trackBuffered: Color(0x8CFFFFFF),
    disc: Color(0x00000000),
    discFill: Color(0x00000000),
    discGlyph: Color(0xFFFFFFFF),
    discBorder: Color(0x00000000),
    topLift: Color(0x00000000),
    bottomGradient: <Color>[Color(0x00000000), Color(0x00000000)],
    shadows: PlayerColors.controlShadows,
  );

  /// The dark-glyph state: the same near-black ink the light theme uses. No
  /// shadow, so black glyphs do not pick up a halo.
  static const PlayerPalette ink = PlayerPalette(
    foreground: Color(0xFF101214),
    secondaryForeground: Color(0xE6101214),
    scrim: Color(0x00000000),
    trackInactive: Color(0x59101214),
    trackBuffered: Color(0x8C101214),
    disc: Color(0x00000000),
    discFill: Color(0x00000000),
    discGlyph: Color(0xFF101214),
    discBorder: Color(0x00000000),
    topLift: Color(0x00000000),
    bottomGradient: <Color>[Color(0x00000000), Color(0x00000000)],
    shadows: <Shadow>[],
  );

  /// Both themes look the same on the same frame: the frame decides, not the
  /// theme.
  static const PlayerPalette light = white;
  static const PlayerPalette dark = white;

  /// The light-glyph state, named for what it is.
  static const PlayerPalette white = _whitePalette;

  /// Luminance above which the frame counts as bright.
  static const double threshold = 0.45;

  final Color foreground;
  final Color secondaryForeground;
  final Color scrim;
  final Color trackInactive;
  final Color trackBuffered;
  final Color disc;

  /// The play/pause disc: near-solid dark in the dark theme, solid white in the
  /// light one, each with a hairline so it exists as a shape on any frame.
  final Color discFill;
  final Color discGlyph;
  final Color discBorder;

  /// The short lift behind the title bar, and the two stops of the bottom strip.
  final Color topLift;
  final List<Color> bottomGradient;

  /// The glyph shadow: kept on the light state, absent on the ink state.
  final List<Shadow> shadows;

  static PlayerPalette forLuminance(double luminance) =>
      luminance > threshold ? ink : white;

  /// Enter the ink state above [inkEnter], leave it below [inkLeave]. The gap
  /// between the two is the hysteresis: a frame hovering at the boundary keeps
  /// whatever state it already had instead of flipping every sample.
  static const double inkEnter = 0.62;
  static const double inkLeave = 0.48;

  /// The state this band should show, given what it showed a moment ago.
  static bool inkFor(double luminance, bool currentlyInk) =>
      currentlyInk ? luminance > inkLeave : luminance > inkEnter;

  /// A palette eased between the two states, for the 200ms transition.
  static PlayerPalette lerp(PlayerPalette a, PlayerPalette b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    Color mix(Color x, Color y) => Color.lerp(x, y, t)!;
    return PlayerPalette(
      foreground: mix(a.foreground, b.foreground),
      secondaryForeground: mix(a.secondaryForeground, b.secondaryForeground),
      scrim: mix(a.scrim, b.scrim),
      trackInactive: mix(a.trackInactive, b.trackInactive),
      trackBuffered: mix(a.trackBuffered, b.trackBuffered),
      disc: mix(a.disc, b.disc),
      discFill: mix(a.discFill, b.discFill),
      discGlyph: mix(a.discGlyph, b.discGlyph),
      discBorder: mix(a.discBorder, b.discBorder),
      topLift: mix(a.topLift, b.topLift),
      bottomGradient: <Color>[
        mix(a.bottomGradient.first, b.bottomGradient.first),
        mix(a.bottomGradient.last, b.bottomGradient.last),
      ],
      shadows: t < 0.5 ? a.shadows : b.shadows,
    );
  }
}
