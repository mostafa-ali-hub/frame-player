/// Seek bar: a 48dp touch strip that floats above the bottom actions.
///
/// Elapsed time sits on the reading-start side; in Arabic the track fills from
/// the right so the fill and the label agree. A-B markers are drawn on the same
/// track. Contrast is a token decision, not a local one (see PlayerColors).
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/player_tokens.dart';

class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({
    required this.position,
    required this.duration,
    required this.buffered,
    required this.onSeek,
    required this.onScrubStart,
    required this.onScrubEnd,
    this.abStartMs,
    this.abEndMs,
    this.pendingAMs,
    this.rtl = false,
    required this.palette,
    super.key,
  });

  final Duration position;
  final Duration duration;
  final Duration buffered;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onScrubStart;
  final VoidCallback onScrubEnd;
  final int? abStartMs;
  final int? abEndMs;
  final int? pendingAMs;
  final bool rtl;
  final PlayerPalette palette;

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  double? _dragFraction;

  int get _durationMs => widget.duration.inMilliseconds;

  double get _fraction {
    if (_dragFraction != null) return _dragFraction!;
    if (_durationMs <= 0) return 0;
    return (widget.position.inMilliseconds / _durationMs).clamp(0.0, 1.0);
  }

  double get _bufferedFraction {
    if (_durationMs <= 0) return 0;
    return (widget.buffered.inMilliseconds / _durationMs).clamp(0.0, 1.0);
  }

  double _fractionFor(Offset localPosition, double width) {
    final double raw = (localPosition.dx / width).clamp(0.0, 1.0);
    return widget.rtl ? 1 - raw : raw;
  }

  void _seekToFraction(double fraction) {
    if (_durationMs <= 0) return;
    widget.onSeek(
      Duration(milliseconds: (fraction * _durationMs).round()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            '${_formatTimecode(widget.position)} / '
            '${_formatTimecode(widget.duration)}',
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: widget.palette.foreground,
              fontSize: PlayerType.time,
              fontFeatures: const <FontFeature>[
                FontFeature.tabularFigures(),
              ],
              shadows: widget.palette.shadows,
            ),
          ),
        ),
        const SizedBox(height: PlayerSizes.gapS),
        SizedBox(
          height: PlayerSizes.seekStrip,
          child: Padding(
            padding: EdgeInsets.zero,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (TapDownDetails details) {
                    widget.onScrubStart();
                    final double fraction =
                        _fractionFor(details.localPosition, width);
                    setState(() => _dragFraction = fraction);
                    _seekToFraction(fraction);
                    widget.onScrubEnd();
                    setState(() => _dragFraction = null);
                  },
                  onHorizontalDragStart: (DragStartDetails details) {
                    widget.onScrubStart();
                    setState(() {
                      _dragFraction =
                          _fractionFor(details.localPosition, width);
                    });
                  },
                  onHorizontalDragUpdate: (DragUpdateDetails details) {
                    setState(() {
                      _dragFraction =
                          _fractionFor(details.localPosition, width);
                    });
                  },
                  onHorizontalDragEnd: (DragEndDetails details) {
                    final double? fraction = _dragFraction;
                    if (fraction != null) _seekToFraction(fraction);
                    setState(() => _dragFraction = null);
                    widget.onScrubEnd();
                  },
                  child: SizedBox(
                    height: PlayerSizes.seekStrip,
                    child: Center(
                      child: SizedBox(
                        height: PlayerSizes.seekTrack,
                        child: CustomPaint(
                          size: Size(width, PlayerSizes.seekTrack),
                          painter: _SeekPainter(
                            palette: widget.palette,
                            progress: _fraction,
                            buffered: _bufferedFraction,
                            rtl: widget.rtl,
                            abStartMs: widget.abStartMs,
                            abEndMs: widget.abEndMs,
                            pendingAMs: widget.pendingAMs,
                            durationMs: _durationMs,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// `01:12:30` under an hour, `1:12:30` above it stays the same width thanks to
/// tabular figures.
String _formatTimecode(Duration d) {
  final int totalSeconds = d.inSeconds;
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  final String mm = minutes.toString().padLeft(2, '0');
  final String ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$mm:$ss';
}

class _SeekPainter extends CustomPainter {
  const _SeekPainter({
    required this.palette,
    required this.progress,
    required this.buffered,
    required this.rtl,
    required this.abStartMs,
    required this.abEndMs,
    required this.pendingAMs,
    required this.durationMs,
  });

  final PlayerPalette palette;
  final double progress;
  final double buffered;
  final bool rtl;
  final int? abStartMs;
  final int? abEndMs;
  final int? pendingAMs;
  final int durationMs;

  double _x(double fraction, double width) =>
      rtl ? width - width * fraction : width * fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height / 2;
    final double w = size.width;
    final Paint track = Paint()
      ..color = palette.trackInactive
      ..strokeWidth = PlayerSizes.seekTrack
      ..strokeCap = StrokeCap.round;
    final Paint bufferedPaint = Paint()
      ..color = palette.trackBuffered
      ..strokeWidth = PlayerSizes.seekTrack
      ..strokeCap = StrokeCap.round;
    final Paint active = Paint()
      ..color = palette.foreground
      ..strokeWidth = PlayerSizes.seekTrack
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(_x(0, w), y), Offset(_x(1, w), y), track);
    if (buffered > 0) {
      canvas.drawLine(
        Offset(_x(0, w), y),
        Offset(_x(buffered, w), y),
        bufferedPaint,
      );
    }
    canvas.drawLine(
      Offset(_x(0, w), y),
      Offset(_x(progress, w), y),
      active,
    );

    if (durationMs > 0 && abStartMs != null && abEndMs != null) {
      final double a = _x(abStartMs! / durationMs, w);
      final double b = _x(abEndMs! / durationMs, w);
      final Paint range = Paint()
        ..color = palette.trackBuffered
        ..strokeWidth = PlayerSizes.seekTrack + 2
        ..strokeCap = StrokeCap.butt;
      canvas.drawLine(Offset(a, y), Offset(b, y), range);
      final Paint marker = Paint()
        ..color = palette.foreground
        ..strokeWidth = 2;
      for (final double x in <double>[a, b]) {
        canvas.drawLine(
          Offset(x, y - PlayerSizes.gapS),
          Offset(x, y + PlayerSizes.gapS),
          marker,
        );
      }
    } else if (durationMs > 0 && pendingAMs != null) {
      final double a = _x(pendingAMs! / durationMs, w);
      canvas.drawLine(
        Offset(a, y - PlayerSizes.gapS),
        Offset(a, y + PlayerSizes.gapS),
        Paint()
          ..color = palette.foreground
          ..strokeWidth = 2,
      );
    }

    canvas.drawCircle(
      Offset(_x(progress, w), y),
      PlayerSizes.seekThumb,
      Paint()..color = palette.foreground,
    );
  }

  @override
  bool shouldRepaint(_SeekPainter old) =>
      old.palette != palette ||
      old.progress != progress ||
      old.buffered != buffered ||
      old.rtl != rtl ||
      old.abStartMs != abStartMs ||
      old.abEndMs != abEndMs ||
      old.pendingAMs != pendingAMs ||
      old.durationMs != durationMs;
}
