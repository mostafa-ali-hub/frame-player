// Captures of the redesigned screens from the app's own widget tree.
//   flutter test test/screenshot/redesign_shots_test.dart --update-goldens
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
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/router/app_shell.dart';

Future<void> _loadFonts() async {
  final Map<String, List<String>> families = <String, List<String>>{
    'NotoSansArabic': <String>['assets/fonts/NotoSansArabic-Regular.ttf'],
    'Roboto': <String>['assets/fonts/Roboto-Regular.ttf'],
    'IBMPlexSansArabic': <String>[
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    ],
    'Inter': <String>['test/fixtures/Inter-400.ttf'],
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
  // One external subtitle track, the way a sidecar file shows up after it
  // loads itself next to the video.
  handler('dev.flutter.pigeon.frame.PlayerApi.getTracks', <Object?>[]);
  handler('dev.flutter.pigeon.frame.PlayerApi.getState', <String, Object?>{
    'isPlaying': false,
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
  handler('dev.flutter.pigeon.frame.ThumbnailApi.cacheSizeBytes', 0);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.setCacheLimitBytes', null);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.clearCache', null);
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
  messenger.setMockMethodCallHandler(
    const MethodChannel('flutter/platform_views'),
    (MethodCall call) async =>
        call.method == 'create' ? <String, Object?>{'textureId': 0} : null,
  );
}

Future<AppDatabase> _seed(String theme) async {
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
          key: 'resume_on_open',
          value: 'false',
          updatedAt: now,
        ),
      );
  await db.into(db.settings).insert(
        SettingsCompanion.insert(
          key: 'language_code',
          value: 'ar',
          updatedAt: now,
        ),
      );
  const List<String> names = <String>[
    'رحلة الحل - الجزء الأول',
    'دورة برمجة - الدرس ٤',
    'محاضرة ١٢ - تحليل البيانات',
    'وثائقي الطبيعة',
  ];
  for (int i = 0; i < names.length; i++) {
    await db.into(db.videos).insert(
          VideosCompanion.insert(
            id: 'v$i',
            uri: 'content://documents/document/v$i',
            name: '${names[i]}.mp4',
            durationMs: const Value(7450000),
            sizeBytes: const Value(1288490188),
            width: const Value(1920),
            height: const Value(1080),
            addedAt: now.subtract(Duration(days: i)),
          ),
        );
  }
  await db.into(db.resumePositions).insert(
        ResumePositionsCompanion.insert(
          videoId: 'v0',
          positionMs: 4350000,
          updatedAt: now,
        ),
      );
  await db.into(db.history).insert(
        HistoryCompanion.insert(
          id: 'h0',
          videoId: 'v0',
          playedAt: now,
          positionMs: const Value(4350000),
        ),
      );
  const List<String> folderNames = <String>['أفلام', 'مسلسلات', 'تنزيلات'];
  const List<String> folderPaths = <String>['Movies', 'Series', 'Download'];
  for (int i = 0; i < folderNames.length; i++) {
    await db.into(db.folders).insert(
          FoldersCompanion.insert(
            id: 'f$i',
            uri: 'content://com.android.externalstorage.documents/tree/'
                'primary%3A${folderPaths[i]}',
            name: folderNames[i],
            videoCount: Value(3 + i),
            totalSizeBytes: const Value(13314398617),
            totalDurationMs: Value(7450000 * (3 + i)),
          ),
        );
  }
  return db;
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    _mockNativeChannels();
  });

  for (final String theme in <String>['dark', 'light']) {
    testWidgets('redesign $theme', (WidgetTester tester) async {
      const Size portrait = Size(393, 852);
      tester.view.physicalSize = portrait * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = await _seed(theme);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const RepaintBoundary(
            key: ValueKey<String>('capture'),
            child: FrameApp(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        await expectLater(
          find.byKey(const ValueKey<String>('capture')),
          matchesGoldenFile('shots/redesign/$name-$theme.png'),
        );
      }

      await capture('home');

      final GoRouter router =
          GoRouter.of(tester.element(find.byType(AppShell)));
      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      // Turn audio only on here: the player's overflow sheet below reads the
      // same stored value, so both captures show the same state.
      await tester.tap(find.widgetWithText(SwitchListTile, 'صوت فقط'));
      await tester.pump(const Duration(milliseconds: 300));
      await capture('settings');

      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, -260),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await capture('settings-switches');
      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, 260),
      );
      await tester.pump(const Duration(milliseconds: 400));

      router.go('/player?videoId=v0');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await capture('player-portrait');

      // Sheets that carry the new features: speed (pitch correction) and the
      // overflow sheet (audio only). Opened by tapping the real chrome.
      await tester.tap(find.byIcon(Icons.speed).first);
      await tester.pumpAndSettle();
      await capture('player-speed-sheet');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_horiz).first);
      await tester.pumpAndSettle();
      await capture('player-more-sheet');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      tester.view.physicalSize = const Size(852, 393) * 3;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await capture('player-landscape');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
