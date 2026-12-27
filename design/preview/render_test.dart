// Renders the player design preview to PNG. Throwaway harness:
//   flutter test design/preview/render_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'player_design.dart';

Future<void> _loadFonts() async {
  final Map<String, List<String>> families = <String, List<String>>{
    'IBMPlexSansArabic': <String>[
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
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

void main() {
  setUpAll(_loadFonts);

  const Map<String, Size> sizes = <String, Size>{
    'portrait': Size(393, 852),
    'landscape': Size(852, 393),
  };
  const Map<PlayerDesignState, String> states = <PlayerDesignState, String>{
    PlayerDesignState.controls: '1-controls',
    PlayerDesignState.clean: '2-clean',
    PlayerDesignState.gesture: '4-gesture-scrub',
  };

  for (final String lang in <String>['ar', 'en']) {
    for (final MapEntry<String, Size> size in sizes.entries) {
      for (final MapEntry<PlayerDesignState, String> state in states.entries) {
        // The landscape frame only needs the visible-controls variant plus the
        // gesture state; the clean frame is identical in both orientations.
        if (size.key == 'landscape' &&
            state.key == PlayerDesignState.clean) {
          continue;
        }
        testWidgets('${state.value} ${size.key} $lang',
            (WidgetTester tester) async {
          tester.view.physicalSize = size.value * 3;
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                fontFamily: lang == 'ar' ? 'IBMPlexSansArabic' : 'Inter',
              ),
              home: SizedBox(
                width: size.value.width,
                height: size.value.height,
                child: PlayerDesign(
                  state: state.key,
                  arabic: lang == 'ar',
                  size: size.value,
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 120));
          await expectLater(
            find.byType(PlayerDesign),
            matchesGoldenFile(
              'shots/${state.value}-${size.key}-$lang.png',
            ),
          );
        });
      }
      // Sheet state, one per size and language.
      testWidgets('5-sheet ${size.key} $lang', (WidgetTester tester) async {
        tester.view.physicalSize = size.value * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: lang == 'ar' ? 'IBMPlexSansArabic' : 'Inter',
            ),
            home: SizedBox(
              width: size.value.width,
              height: size.value.height,
              child: PlayerDesign(
                state: PlayerDesignState.sheet,
                arabic: lang == 'ar',
                size: size.value,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        await expectLater(
          find.byType(PlayerDesign),
          matchesGoldenFile('shots/5-sheet-${size.key}-$lang.png'),
        );
      });
    }
  }
}
