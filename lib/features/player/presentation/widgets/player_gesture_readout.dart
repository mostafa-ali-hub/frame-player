/// One large centred readout for the gesture in progress.
///
/// Timecodes are left-to-right content even on the Arabic screen: inside an RTL
/// paragraph the bidi algorithm moves the sign to the end of the number.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/player_tokens.dart';

class PlayerGestureReadout extends StatelessWidget {
  const PlayerGestureReadout({
    required this.primary,
    required this.secondary,
    required this.palette,
    super.key,
  });

  /// The delta, e.g. `+00:42` or `-10s`.
  final String primary;

  /// Target and total, e.g. `01:13:12 / 02:04:10`.
  final String? secondary;
  final PlayerPalette palette;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: PlayerSizes.gapXl,
          vertical: PlayerSizes.gapL,
        ),
        decoration: const BoxDecoration(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                primary,
                style: TextStyle(
                  color: palette.foreground,
                  fontSize: PlayerType.gestureReadout,
                  fontWeight: FontWeight.w700,
                  shadows: PlayerColors.controlShadows,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              if (secondary != null) ...<Widget>[
                const SizedBox(height: PlayerSizes.gapXs),
                Text(
                  secondary!,
                  style: TextStyle(
                    color: palette.secondaryForeground,
                    fontSize: PlayerType.gestureSub,
                    shadows: PlayerColors.controlShadows,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
