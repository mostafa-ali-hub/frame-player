/// Frame's own subtitle renderer.
///
/// Two independent tracks: the primary one sits at the bottom, the second one
/// directly above it, each with its own delay. Media3's native subtitle layer
/// is hidden whenever this widget has something to draw.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/player/subtitle_cues.dart';

class SubtitleLayer extends StatelessWidget {
  const SubtitleLayer({
    required this.primary,
    required this.secondary,
    required this.compact,
    super.key,
  });

  final List<SubtitleCue> primary;
  final List<SubtitleCue> secondary;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (primary.isEmpty && secondary.isEmpty) {
      return const SizedBox.shrink();
    }
    final double size = compact ? 16 : 22;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            bottom: compact ? 72 : 96,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final SubtitleCue cue in secondary)
                _SubtitleText(text: cue.text, size: size * 0.9),
              for (final SubtitleCue cue in primary)
                _SubtitleText(text: cue.text, size: size),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubtitleText extends StatelessWidget {
  const _SubtitleText({required this.text, required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: Directionality.of(context),
        style: TextStyle(
          color: Colors.white,
          fontSize: size,
          height: 1.3,
          fontWeight: FontWeight.w600,
          shadows: const <Shadow>[
            Shadow(blurRadius: 4, color: Colors.black, offset: Offset(0, 1)),
            Shadow(blurRadius: 8, color: Colors.black54),
          ],
        ),
      ),
    );
  }
}
