/// Centre transport, Next Player style: three bare glyphs, no discs, laid out
/// left to right like the seek bar whatever the app's reading direction is.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/player_tokens.dart';

class PlayerTransport extends StatelessWidget {
  const PlayerTransport({
    required this.isPlaying,
    required this.onPlayPause,
    required this.onSeekBack,
    required this.onSeekForward,
    required this.playLabel,
    required this.pauseLabel,
    required this.seekBackLabel,
    required this.seekForwardLabel,
    required this.landscape,
    required this.palette,
    super.key,
  });

  final bool isPlaying;
  final VoidCallback onPlayPause;
  final VoidCallback onSeekBack;
  final VoidCallback onSeekForward;
  final String playLabel;
  final String pauseLabel;
  final String seekBackLabel;
  final String seekForwardLabel;
  final bool landscape;
  final PlayerPalette palette;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          _TransportButton(
            icon: Icons.skip_previous,
            size: PlayerSizes.transportGlyph,
            semanticLabel: seekBackLabel,
            onPressed: onSeekBack,
            palette: palette,
          ),
          const SizedBox(width: PlayerSizes.transportGap * 2),
          _TransportButton(
            icon: isPlaying ? Icons.pause : Icons.play_arrow,
            size: PlayerSizes.transportGlyph + 4,
            semanticLabel: isPlaying ? pauseLabel : playLabel,
            onPressed: onPlayPause,
            palette: palette,
          ),
          const SizedBox(width: PlayerSizes.transportGap * 2),
          _TransportButton(
            icon: Icons.skip_next,
            size: PlayerSizes.transportGlyph,
            semanticLabel: seekForwardLabel,
            onPressed: onSeekForward,
            palette: palette,
          ),
        ],
      ),
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.size,
    required this.semanticLabel,
    required this.onPressed,
    required this.palette,
  });

  final IconData icon;
  final double size;
  final String semanticLabel;
  final VoidCallback onPressed;
  final PlayerPalette palette;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkResponse(
        onTap: onPressed,
        radius: PlayerSizes.transportTarget / 2,
        child: SizedBox(
          width: PlayerSizes.transportTarget,
          height: PlayerSizes.transportTarget,
          child: Center(
            child: Icon(
              icon,
              size: size,
              color: palette.foreground,
              shadows: palette.shadows,
            ),
          ),
        ),
      ),
    );
  }
}
