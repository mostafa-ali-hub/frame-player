// Restyled player: no scrim, one bottom strip, transport centred.
//
// The control overlay here is the shipped widget (PlayerControlsOverlay) driven
// by the shipped tokens. The picture behind it is a painted stand-in for a
// light and a dark video frame, because a widget test has no decoder; the
// luminance values handed to the overlay are the ones that stand-in would
// report, so the adaptive palette runs for real.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frame/core/design/player_tokens.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/theme/app_theme.dart';
import 'package:frame/core/player/player_state.dart';
import 'package:frame/features/player/presentation/pages/player_page.dart';
import 'package:frame/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  final Map<String, List<String>> families = <String, List<String>>{
    'NotoSansArabic': <String>['assets/fonts/NotoSansArabic-Regular.ttf'],
    'IBMPlexSansArabic': <String>[
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    ],
    'Inter': <String>[
      'test/fixtures/Inter-400.ttf',
      'test/fixtures/Inter-600.ttf',
      'test/fixtures/Inter-700.ttf',
    ],
    'MaterialIcons': <String>[
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/sdk/flutter'}'
          '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ],
  };
  for (final MapEntry<String, List<String>> entry in families.entries) {
    final FontLoader loader = FontLoader(entry.key);
    for (final String path in entry.value) {
      final Uint8List bytes = File(path).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}

/// A painted stand-in frame: bright daylight or a dark night shot.
class _Frame extends StatelessWidget {
  const _Frame({required this.bright});

  final bool bright;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: bright
              ? const <Color>[
                  Color(0xFFBFD9EC),
                  Color(0xFFE8DCC4),
                  Color(0xFF8C9A78),
                ]
              : const <Color>[
                  Color(0xFF0B1016),
                  Color(0xFF16202A),
                  Color(0xFF05070A),
                ],
        ),
      ),
      child: CustomPaint(painter: _ScenePainter(bright: bright)),
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({required this.bright});

  final bool bright;

  @override
  void paint(Canvas canvas, Size size) {
    final double horizon = size.height * 0.62;
    final Paint hill = Paint()
      ..color = bright ? const Color(0xFF6E7F63) : const Color(0xFF0A0E12);
    final Path ridge = Path()
      ..moveTo(0, horizon)
      ..lineTo(size.width * 0.22, horizon - size.height * 0.06)
      ..lineTo(size.width * 0.44, horizon + size.height * 0.01)
      ..lineTo(size.width * 0.66, horizon - size.height * 0.08)
      ..lineTo(size.width, horizon - size.height * 0.02)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(ridge, hill);
    // No painted ornaments: at capture scale anything drawn here reads as UI.
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.bright != bright;
}

PlayerUiState _state({required bool bright, required bool landscape}) {
  final double luminance = bright ? 0.78 : 0.04;
  return PlayerUiState(
    video: Video(
      id: 'v0',
      uri: 'content://documents/document/v0',
      name: 'رحلة الحل - الجزء الأول.mp4',
      duration: const Duration(minutes: 44, seconds: 10),
      sizeBytes: 1288490188,
      addedAt: DateTime(2026),
    ),
    isPlaying: true,
    position: const Duration(minutes: 12, seconds: 30),
    duration: const Duration(minutes: 44, seconds: 10),
    buffered: const Duration(minutes: 30),
    isLandscape: landscape,
    controlsVisible: true,
    topLuminance: luminance,
    centerLuminance: luminance,
    bottomLuminance: luminance,
  );
}

void main() {
  setUpAll(_loadFonts);

  const Map<String, Size> sizes = <String, Size>{
    'portrait': Size(393, 852),
    'landscape': Size(852, 393),
  };

  for (final MapEntry<String, Size> entry in sizes.entries) {
    for (final String theme in <String>['dark', 'light']) {
      testWidgets('player ${entry.key} $theme', (WidgetTester tester) async {
        final Size size = entry.value;
        tester.view.physicalSize = size * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final bool brightFrame = theme == 'light';
        final PlayerUiState state =
            _state(bright: brightFrame, landscape: entry.key == 'landscape');
        // The chrome follows the frame: bright bands get ink glyphs.
        final bool ink = PlayerPalette.inkFor(state.topLuminance, false);

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme == 'dark' ? AppTheme.dark : AppTheme.light,
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: RepaintBoundary(
                key: const ValueKey<String>('capture'),
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        _Frame(bright: brightFrame),
                        PlayerControlsOverlay(
                          state: state,
                          palette: PlayerPalette.white,
                          inkTop: ink,
                          inkCenter: ink,
                          inkBottom: ink,
                          l10n: lookupAppLocalizations(const Locale('ar')),
                          landscape: entry.key == 'landscape',
                          onClose: () {},
                          onMore: () {},
                          onBookmarks: () {},
                          onAudioTrack: () {},
                          onNight: () {},
                          onPip: () {},
                          onPlayPause: () {},
                          onSeekBack: () {},
                          onSeekForward: () {},
                          onSeek: (Duration d) {},
                          onScrubStart: () {},
                          onScrubEnd: () {},
                          onSubtitles: () {},
                          onSpeed: () {},
                          onAspect: () {},
                          onAbLoop: () {},
                          onLock: () {},
                          onFullscreen: () {},
                          onInteract: () {},
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await expectLater(
          find.byKey(const ValueKey<String>('capture')),
          matchesGoldenFile('shots/theme/player-${entry.key}-$theme.png'),
        );
      });
    }
  }

  testWidgets('player portrait bright frame', (WidgetTester tester) async {
    // A deliberately bright frame: the chrome has to flip to ink glyphs.
    const Size size = Size(393, 852);
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final PlayerUiState state = _state(bright: true, landscape: false);
    final bool ink = PlayerPalette.inkFor(state.topLuminance, false);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: const ValueKey<String>('capture'),
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: Material(
                type: MaterialType.transparency,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0xFFFFFFFF),
                            Color(0xFFF3F6F9),
                            Color(0xFFE4EBF1),
                          ],
                        ),
                      ),
                    ),
                    PlayerControlsOverlay(
                      state: state,
                      palette: PlayerPalette.white,
                      inkTop: ink,
                      inkCenter: ink,
                      inkBottom: ink,
                      l10n: lookupAppLocalizations(const Locale('ar')),
                      landscape: false,
                      onClose: () {},
                      onMore: () {},
                      onBookmarks: () {},
                      onAudioTrack: () {},
                      onNight: () {},
                      onPip: () {},
                      onPlayPause: () {},
                      onSeekBack: () {},
                      onSeekForward: () {},
                      onSeek: (Duration d) {},
                      onScrubStart: () {},
                      onScrubEnd: () {},
                      onSubtitles: () {},
                      onSpeed: () {},
                      onAspect: () {},
                      onAbLoop: () {},
                      onLock: () {},
                      onFullscreen: () {},
                      onInteract: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byKey(const ValueKey<String>('capture')),
      matchesGoldenFile('shots/theme/player-portrait-bright.png'),
    );
  });
}
