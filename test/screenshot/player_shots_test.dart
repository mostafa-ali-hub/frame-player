// Screenshots of the real player screen, rendered from the built widgets.
//   flutter test test/screenshot/player_shots_test.dart --update-goldens
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/app.dart';
import 'package:frame/core/database/app_database.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/di/app_providers.dart';
import 'package:frame/core/router/app_shell.dart';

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

void _mockNativeChannels() {
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const StandardMessageCodec codec = StandardMessageCodec();
  void handler(String channel, Object? reply) {
    messenger.setMockMessageHandler(
      channel,
      (ByteData? message) async => codec.encodeMessage(<Object?>[reply]),
    );
  }

  for (final String method in <String>[
    'setScreenshotProtection',
    'setAudioOnly',
    'setPitchCorrection',
    'setScreenBrightness',
    'setVolume',
    'setSpeed',
    'pause',
    'play',
    'seekTo',
    'release',
    'setAbLoop',
    'setRepeatMode',
    'selectTrack',
    'loadQueue',
    'loadExternalSubtitle',
    'setAspectMode',
    'next',
    'previous',
    'enterPip',
    'setNativeSubtitleVisible',
    'setRefreshRateMatch',
  ]) {
    handler('dev.flutter.pigeon.frame.PlayerApi.$method', null);
  }
  handler('dev.flutter.pigeon.frame.PlayerApi.getTracks', <Object?>[]);
  handler('dev.flutter.pigeon.frame.PlayerApi.getState', <String, Object?>{
    'isPlaying': true,
    'positionMs': 4350000,
    'durationMs': 7450000,
    'bufferedMs': 5500000,
    'speed': 1.0,
    'volume': 1.0,
    'repeatMode': 'off',
    'isBuffering': false,
    'hasNext': false,
    'hasPrevious': false,
  });
  handler('dev.flutter.pigeon.frame.StorageApi.readTextFile', '');
  handler('dev.flutter.pigeon.frame.ThumbnailApi.getThumbnail', '');
  handler('dev.flutter.pigeon.frame.ThumbnailApi.setCacheLimitBytes', null);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.clearCache', null);
  // The native player view is a platform view; in a widget test it needs a
  // texture id, otherwise the create call throws after the frame is captured.
  messenger.setMockMethodCallHandler(
    const MethodChannel('flutter/platform_views'),
    (MethodCall call) async =>
        call.method == 'create' ? <String, Object?>{'textureId': 0} : null,
  );
  handler('dev.flutter.pigeon.frame.ThumbnailApi.cacheSizeBytes', 0);
  for (final String method in <String>[
    'pickFolder',
    'pickVideoFiles',
    'pickSubtitleFile',
    'listVideosInFolder',
    'getDocumentInfo',
    'releasePermission',
  ]) {
    handler('dev.flutter.pigeon.frame.StorageApi.$method', null);
  }
  handler('dev.flutter.pigeon.frame.StorageApi.hasPersistedPermission', false);
}

Future<AppDatabase> _seed(String theme, String language) async {
  final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
  final DateTime now = DateTime.now();
  await db.into(db.settings).insert(
        SettingsCompanion.insert(
          key: 'theme_mode',
          value: theme,
          updatedAt: now,
        ),
      );
  await db.into(db.settings).insert(
        SettingsCompanion.insert(
          key: 'language_code',
          value: language,
          updatedAt: now,
        ),
      );
  await db.into(db.videos).insert(
        VideosCompanion.insert(
          id: 'v1',
          uri: 'content://documents/document/v1',
          name: language == 'ar'
              ? 'رحلة الحل - الجزء الأول.mp4'
              : 'Journey of the Solution - Part One.mp4',
          durationMs: const Value(7450000),
          sizeBytes: const Value(1288490188),
          width: const Value(1920),
          height: const Value(1080),
          addedAt: now,
        ),
      );
  await db.into(db.resumePositions).insert(
        ResumePositionsCompanion.insert(
          videoId: 'v1',
          positionMs: 4350000,
          updatedAt: now,
        ),
      );
  return db;
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    _mockNativeChannels();
  });

  const Map<String, Size> sizes = <String, Size>{
    'portrait': Size(393, 852),
    'landscape': Size(852, 393),
  };

  for (final String lang in <String>['ar', 'en']) {
    for (final MapEntry<String, Size> entry in sizes.entries) {
      final String sizeName = entry.key;
      final Size size = entry.value;

      testWidgets('player $sizeName $lang', (WidgetTester tester) async {
        tester.view.physicalSize = size * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = await _seed('dark', lang);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            // One capture boundary around the whole app, so the golden includes
            // whatever is on top (the sheet lives in the navigator overlay).
            child: const RepaintBoundary(
              key: ValueKey<String>('capture'),
              child: FrameApp(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 600));

        GoRouter.of(tester.element(find.byType(AppShell)))
            .go('/player?videoId=v1');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 400));

        await expectLater(
          find.byKey(const ValueKey<String>('capture')),
          matchesGoldenFile('shots/player/controls-$sizeName-$lang.png'),
        );

        if (sizeName == 'portrait') {
          // Hide every control the way the screen does, then verify the frame
          // really changed before trusting it.
          final ProviderContainer container = ProviderScope.containerOf(
            tester.element(find.byType(FrameApp)),
          );
          // A tap on empty video space hides everything: asserted here so the
          // screenshots are known to be the real behaviour.
          await tester.tapAt(Offset(size.width * 0.2, size.height * 0.3));
          await tester.pump(const Duration(milliseconds: 700));
          await tester.pumpAndSettle();
          expect(
            container.read(playerControllerProvider).controlsVisible,
            isFalse,
            reason: 'a tap on empty video hides every control',
          );
          await expectLater(
            find.byKey(const ValueKey<String>('capture')),
            matchesGoldenFile('shots/player/clean-$sizeName-$lang.png'),
          );

          // Tap again: they come back.
          await tester.tapAt(Offset(size.width * 0.2, size.height * 0.3));
          await tester.pump(const Duration(milliseconds: 700));
          await tester.pumpAndSettle();
          expect(
            container.read(playerControllerProvider).controlsVisible,
            isTrue,
            reason: 'a second tap brings every control back',
          );
          await expectLater(
            find.byKey(const ValueKey<String>('capture')),
            matchesGoldenFile('shots/player/back-$sizeName-$lang.png'),
          );

          // The sheet behind the subtitles action.
          await tester.tap(find.byIcon(Icons.subtitles_outlined).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await expectLater(
            find.byKey(const ValueKey<String>('capture')),
            matchesGoldenFile('shots/player/sheet-$sizeName-$lang.png'),
          );
          await tester.tapAt(const Offset(10, 10));
          await tester.pump(const Duration(milliseconds: 500));

          // Gesture readout mid horizontal scrub.
          final TestGesture gesture = await tester.startGesture(
            Offset(size.width * 0.5, size.height * 0.62),
          );
          await gesture.moveBy(const Offset(40, 0));
          await tester.pump(const Duration(milliseconds: 16));
          await gesture.moveBy(const Offset(40, 0));
          await tester.pump(const Duration(milliseconds: 16));
          await expectLater(
            find.byKey(const ValueKey<String>('capture')),
            matchesGoldenFile('shots/player/gesture-$sizeName-$lang.png'),
          );
          await gesture.up();
          await tester.pump(const Duration(milliseconds: 100));
        }

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
