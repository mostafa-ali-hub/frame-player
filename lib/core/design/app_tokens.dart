/// App-wide design tokens (approved redesign).
///
/// Colours live in `app_colors.dart`; these are the shape, spacing and type
/// values every screen shares.
library;

abstract final class AppRadii {
  /// Shelf and large surface corner.
  static const double shelf = 28;

  /// Cards and sheets.
  static const double card = 20;

  /// Thumbnails and inputs.
  static const double thumbnail = 16;

  /// Chips and small pills.
  static const double chip = 8;

  /// Fully round: nav pill, play disc, avatars.
  static const double full = 999;
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double page = 16;
}

abstract final class AppTypeSizes {
  static const double body = 16;

  /// Body line height is 24sp: 1.5.
  static const double bodyHeight = 1.5;

  /// The approved tracking for body text.
  static const double bodyLetterSpacing = 0.5;

  static const double title = 22;
  static const double headline = 28;
  static const double label = 14;
  static const double caption = 13;
}
