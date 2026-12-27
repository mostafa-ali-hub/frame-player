/// Bottom icon row, Next Player style: lock alone at the far left, a group of
/// five evenly spaced in the middle, one more at the far right edge.
///
/// Labels live in the semantic label and in the sheet, never under the icon:
/// Arabic labels at 360dp either clip or wrap.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/player_tokens.dart';

class PlayerBottomActions extends StatelessWidget {
  const PlayerBottomActions({
    required this.lockLabel,
    required this.abLabel,
    required this.nightLabel,
    required this.pipLabel,
    required this.aspectLabel,
    required this.moreLabel,
    required this.fullscreenLabel,
    required this.onLock,
    required this.onAbLoop,
    required this.onNight,
    required this.onPip,
    required this.onAspect,
    required this.onMore,
    required this.onFullscreen,
    required this.palette,
    super.key,
  });

  final String lockLabel;
  final String abLabel;
  final String nightLabel;
  final String pipLabel;
  final String aspectLabel;
  final String moreLabel;
  final String fullscreenLabel;
  final VoidCallback onLock;
  final VoidCallback onAbLoop;
  final VoidCallback onNight;
  final VoidCallback onPip;
  final VoidCallback onAspect;
  final VoidCallback onMore;
  final VoidCallback onFullscreen;
  final PlayerPalette palette;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: <Widget>[
          _ActionButton(
            icon: Icons.lock_outline,
            label: lockLabel,
            onPressed: onLock,
            palette: palette,
          ),
          const SizedBox(width: PlayerSizes.gapXs),
          for (final _ActionSpec spec in <_ActionSpec>[
            _ActionSpec(Icons.repeat, abLabel, onAbLoop),
            _ActionSpec(Icons.brightness_2_outlined, nightLabel, onNight),
            _ActionSpec(Icons.picture_in_picture_alt_outlined, pipLabel, onPip),
            _ActionSpec(Icons.aspect_ratio, aspectLabel, onAspect),
            _ActionSpec(Icons.more_horiz, moreLabel, onMore),
          ])
            _ActionButton(
              icon: spec.icon,
              label: spec.label,
              onPressed: spec.onPressed,
              palette: palette,
            ),
          const Spacer(),
          _ActionButton(
            icon: Icons.fullscreen,
            label: fullscreenLabel,
            onPressed: onFullscreen,
            palette: palette,
          ),
        ],
      ),
    );
  }
}

class _ActionSpec {
  const _ActionSpec(this.icon, this.label, this.onPressed);

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.palette,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final PlayerPalette palette;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onPressed,
        radius: PlayerSizes.touchMin / 2,
        child: SizedBox(
          width: PlayerSizes.touchMin,
          height: PlayerSizes.touchMin,
          child: Center(
            child: Icon(
              icon,
              size: PlayerSizes.icon,
              color: palette.foreground,
              shadows: palette.shadows,
            ),
          ),
        ),
      ),
    );
  }
}
