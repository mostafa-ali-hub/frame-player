/// Frame colour system (sketch page 3 — Design System).
///
/// Contrast rules (WCAG 2.2 AA):
/// - Normal text needs >= 4.5:1, large text >= 3:1.
/// - White text on teal #00BFA6 is only ~2.3:1, so primary-button text is
///   dark #101216 on teal (~8:1). Never use white text on the primary colour.
library;

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// The single accent: amber. Used only on the continue-play button, the
  /// selected nav pill and the played part of a progress bar. The player
  /// carries no accent at all. Switches have their own green, below.
  static const Color primary = Color(0xFFE0A139);

  /// Dark background.
  static const Color darkBackground = Color(0xFF0B0D10);

  /// Dark surface (cards, sheets, player chrome).
  static const Color darkSurface = Color(0xFF14171C);

  /// Dark surface variant (pressed / elevated).
  static const Color darkSurfaceVariant = Color(0xFF1C2027);

  /// Dark divider / outline.
  static const Color darkOutline = Color(0xFF262B33);

  /// Dark primary text.
  static const Color darkOnBackground = Color(0xFFF2F4F7);

  /// Dark secondary text.
  static const Color darkOnSurfaceVariant = Color(0xFFA7B0BB);

  /// Light background.
  static const Color lightBackground = Color(0xFFEBEEF1);

  /// Light surface.
  static const Color lightSurface = Color(0xFFFFFFFF);

  /// Light surface variant (chips, input fills).
  static const Color lightSurfaceVariant = Color(0xFFDFE4EA);

  /// Light outline.
  static const Color lightOutline = Color(0xFFCBD2DA);

  /// Light primary text.
  static const Color lightOnBackground = Color(0xFF0F1216);

  /// Light secondary text.
  static const Color lightOnSurfaceVariant = Color(0xFF5A6470);

  /// Error.
  static const Color error = Color(0xFFEF5350);

  /// Text and glyphs on top of the accent.
  static const Color onPrimary = Color(0xFF17120A);

  /// The accent on the light background: the same amber, darkened so it clears
  /// text contrast there.
  static const Color primaryOnLight = Color(0xFFB26A00);

  /// Switch, on: green. 11.2:1 on #0B0D10.
  static const Color switchOnDark = Color(0xFF4ADE80);

  /// Switch, on: green for the light background. 5.3:1 on #EBEEF1.
  static const Color switchOnLight = Color(0xFF12703A);

  /// Switch, off: neutral grey, picked to stay visible as a control rather
  /// than read as disabled. 3.4:1 on #0B0D10 and 3.2:1 on #EBEEF1.
  static const Color switchOffDark = Color(0xFF5F6771);
  static const Color switchOffLight = Color(0xFF7E858D);

  /// The on-track for a given brightness.
  static Color switchOnTrack(Brightness brightness) =>
      brightness == Brightness.dark ? switchOnDark : switchOnLight;

  /// The off-track for a given brightness.
  static Color switchOffTrack(Brightness brightness) =>
      brightness == Brightness.dark ? switchOffDark : switchOffLight;

  /// Player chrome: near-black scrim used behind player controls.
  static const Color playerScrim = Color(0xCC101216);

  /// Subtitle text on video (with shadow, not colour alone).
  static const Color subtitleText = Color(0xFFFFFFFF);
}
