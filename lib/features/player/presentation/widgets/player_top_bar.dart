/// Top bar, Next Player style: back arrow at the far left, file name as plain
/// text beside it, four glyphs on the right. No scrim behind any of it.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/player_tokens.dart';

class PlayerTopBar extends StatelessWidget {
  const PlayerTopBar({
    required this.title,
    required this.backLabel,
    required this.bookmarksLabel,
    required this.speedLabel,
    required this.audioLabel,
    required this.subtitlesLabel,
    required this.onBack,
    required this.onBookmarks,
    required this.onSpeed,
    required this.onAudioTrack,
    required this.onSubtitles,
    required this.landscape,
    required this.palette,
    super.key,
  });

  final String title;
  final String backLabel;
  final String bookmarksLabel;
  final String speedLabel;
  final String audioLabel;
  final String subtitlesLabel;
  final VoidCallback onBack;
  final VoidCallback onBookmarks;
  final VoidCallback onSpeed;
  final VoidCallback onAudioTrack;
  final VoidCallback onSubtitles;
  final bool landscape;
  final PlayerPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: landscape
          ? PlayerSizes.topBarLandscape
          : PlayerSizes.topBarPortrait,
      color: const Color(0x00000000),
      padding: const EdgeInsets.symmetric(horizontal: PlayerSizes.gapL),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: <Widget>[
            PlayerIconButton(
              icon: Icons.arrow_back,
              semanticLabel: backLabel,
              onPressed: onBack,
              color: palette.foreground,
              shadows: palette.shadows,
              size: landscape ? PlayerSizes.iconLarge : PlayerSizes.icon,
            ),
            const SizedBox(width: PlayerSizes.gapL),
            Expanded(
              child: Text(
                title,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.foreground,
                  fontSize: PlayerType.title,
                  fontWeight: FontWeight.w500,
                  shadows: palette.shadows,
                ),
              ),
            ),
            const SizedBox(width: PlayerSizes.gapS),
            PlayerIconButton(
              icon: Icons.queue_music,
              semanticLabel: bookmarksLabel,
              onPressed: onBookmarks,
              color: palette.foreground,
              shadows: palette.shadows,
              size: landscape ? PlayerSizes.iconLarge : PlayerSizes.icon,
            ),
            PlayerIconButton(
              icon: Icons.speed,
              semanticLabel: speedLabel,
              onPressed: onSpeed,
              color: palette.foreground,
              shadows: palette.shadows,
              size: landscape ? PlayerSizes.iconLarge : PlayerSizes.icon,
            ),
            PlayerIconButton(
              icon: Icons.music_note_outlined,
              semanticLabel: audioLabel,
              onPressed: onAudioTrack,
              color: palette.foreground,
              shadows: palette.shadows,
              size: landscape ? PlayerSizes.iconLarge : PlayerSizes.icon,
            ),
            PlayerIconButton(
              icon: Icons.subtitles_outlined,
              semanticLabel: subtitlesLabel,
              onPressed: onSubtitles,
              color: palette.foreground,
              shadows: palette.shadows,
              size: landscape ? PlayerSizes.iconLarge : PlayerSizes.icon,
            ),
          ],
        ),
      ),
    );
  }
}

/// A 48dp square icon button on the frame.
class PlayerIconButton extends StatelessWidget {
  const PlayerIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    required this.color,
    this.size = PlayerSizes.icon,
    this.shadows = const <Shadow>[],
    super.key,
  });

  final double size;
  final List<Shadow> shadows;
  final IconData icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkResponse(
        onTap: onPressed,
        radius: PlayerSizes.touchMin / 2,
        child: SizedBox(
          width: PlayerSizes.touchMin,
          height: PlayerSizes.touchMin,
          child: Center(
            child: Icon(
              icon,
              size: size,
              color: color,
              shadows: shadows,
            ),
          ),
        ),
      ),
    );
  }
}
