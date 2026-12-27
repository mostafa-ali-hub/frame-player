import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frame/app.dart';
import 'package:frame/core/database/app_database.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/router/app_shell.dart';

const _outDir = '/downloads/frame-shots';

/// The native side does not exist in a widget test, so every Pigeon channel is
/// answered here. Void calls get a single null reply; the thumbnail call gets a
/// path that does not exist so the UI falls back to its placeholder.
void _mockNativeChannels() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const codec = StandardMessageCodec();
  void handler(String channel, Object? reply) {
    messenger.setMockMessageHandler(channel, (ByteData? message) async => codec.encodeMessage(<Object?>[reply]));
  }

  for (final method in <String>[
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
  ]) {
    handler('dev.flutter.pigeon.frame.PlayerApi.$method', null);
  }

  handler('dev.flutter.pigeon.frame.ThumbnailApi.getThumbnail', '/nonexistent/thumb.jpg');
  handler('dev.flutter.pigeon.frame.ThumbnailApi.clearCache', null);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.setCacheLimitBytes', null);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.cacheSizeBytes', 0);

  for (final method in <String>['pickFolder', 'pickVideoFiles', 'pickSubtitleFile', 'listVideosInFolder', 'getDocumentInfo', 'releasePermission']) {
    handler('dev.flutter.pigeon.frame.StorageApi.$method', null);
  }
  handler('dev.flutter.pigeon.frame.StorageApi.hasPersistedPermission', false);
}

Future<void> _loadFonts() async {
  final families = <String, List<String>>{
    'IBMPlexSansArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    // The shipped Inter is a variable font; the test renderer needs static
    // instances, so weight-locked copies are generated under test/fixtures.
    'Inter': [
      'test/fixtures/Inter-400.ttf',
      'test/fixtures/Inter-600.ttf',
      'test/fixtures/Inter-700.ttf',
    ],
    'MaterialIcons': ['${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/sdk/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}

Future<AppDatabase> _seed({required String theme, required String language}) async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final now = DateTime.now();

  await db.into(db.settings).insert(SettingsCompanion.insert(
        key: 'theme_mode',
        value: theme,
        updatedAt: now,
      ));
  await db.into(db.settings).insert(SettingsCompanion.insert(
        key: 'language_code',
        value: language,
        updatedAt: now,
      ));

  final videos = <List<Object>>[
    ['v1', 'دورة برمجة - الدرس 4 الدوال', 2538000, 1288490188, 1920, 1080],
    ['v2', 'رحلة الحل - الجزء الأول', 494000, 335544320, 1280, 720],
    ['v3', 'محاضرة 12 - تحليل البيانات', 490000, 734003200, 1920, 1080],
    ['v4', 'وثائقي الطبيعة', 491000, 943718400, 3840, 2160],
    ['v5', 'مقدمة الدورة - الجزء الأول', 760000, 671088640, 1280, 720],
  ];
  for (final v in videos) {
    await db.into(db.videos).insert(VideosCompanion.insert(
          id: v[0] as String,
          uri: 'content://com.android.externalstorage.documents/document/${v[0]}',
          name: v[1] as String,
          durationMs: Value(v[2] as int),
          sizeBytes: Value(v[3] as int),
          width: Value(v[4] as int),
          height: Value(v[5] as int),
          addedAt: now.subtract(Duration(hours: videos.indexOf(v) * 7)),
        ));
  }

  await db.into(db.folders).insert(FoldersCompanion.insert(
        id: 'f1',
        uri: 'content://tree/courses',
        name: 'دورات',
        videoCount: const Value(48),
        totalSizeBytes: const Value(13314398617),
      ));
  await db.into(db.folders).insert(FoldersCompanion.insert(
        id: 'f2',
        uri: 'content://tree/films',
        name: 'أفلام',
        videoCount: const Value(23),
        totalSizeBytes: const Value(34151022592),
      ));
  await db.into(db.folders).insert(FoldersCompanion.insert(
        id: 'f3',
        uri: 'content://tree/lectures',
        name: 'محاضرات',
        videoCount: const Value(64),
        totalSizeBytes: const Value(5583457485),
      ));

  await db.into(db.favorites).insert(FavoritesCompanion.insert(id: 'fav1', videoId: 'v1', createdAt: now));
  await db.into(db.favorites).insert(FavoritesCompanion.insert(id: 'fav2', videoId: 'v3', createdAt: now));

  await db.into(db.history).insert(HistoryCompanion.insert(id: 'h1', videoId: 'v1', playedAt: now.subtract(const Duration(hours: 2)), positionMs: const Value(960000)));
  await db.into(db.history).insert(HistoryCompanion.insert(id: 'h2', videoId: 'v2', playedAt: now.subtract(const Duration(days: 1)), positionMs: const Value(120000)));
  await db.into(db.resumePositions).insert(ResumePositionsCompanion.insert(
        videoId: 'v1',
        positionMs: 960000,
        updatedAt: now.subtract(const Duration(hours: 2)),
      ));

  await db.into(db.playlists).insert(PlaylistsCompanion.insert(id: 'p1', name: 'دورة البرمجة', createdAt: now));
  await db.into(db.playlists).insert(PlaylistsCompanion.insert(id: 'p2', name: 'مراجعة سريعة', createdAt: now));
  await db.into(db.playlistEntries).insert(PlaylistEntriesCompanion.insert(playlistId: 'p1', videoId: 'v1', sortOrder: 0));
  await db.into(db.playlistEntries).insert(PlaylistEntriesCompanion.insert(playlistId: 'p1', videoId: 'v2', sortOrder: 1));
  await db.into(db.playlistEntries).insert(PlaylistEntriesCompanion.insert(playlistId: 'p2', videoId: 'v3', sortOrder: 0));

  await db.into(db.bookmarks).insert(BookmarksCompanion.insert(id: 'b1', videoId: 'v1', timeMs: 461000, note: const Value('تعريف الدوال')));
  await db.into(db.bookmarks).insert(BookmarksCompanion.insert(id: 'b2', videoId: 'v1', timeMs: 1142000, note: const Value('مثال عملي')));

  return db;
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  await expectLater(
    find.byKey(key),
    matchesGoldenFile('shots/$name.png'),
  );
}

Future<void> _runScreens(WidgetTester tester, String theme) async {
  final db = await _seed(theme: theme, language: 'ar');
  final boundaryKey = GlobalKey();

  tester.view.physicalSize = const Size(1179, 2556);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FrameApp(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 600));

  final routes = <String, String>{
    '/home': 'home',
    '/library': 'library',
    '/folders': 'folders',
    '/playlists': 'playlists',
    '/settings': 'settings',
    '/search': 'search',
  };

  for (final entry in routes.entries) {
    final context = tester.element(find.byType(Scaffold).first);
    GoRouter.of(context).go(entry.key);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, boundaryKey, '${entry.value}_$theme');
  }

  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    Directory(_outDir).createSync(recursive: true);
    await _loadFonts();
    _mockNativeChannels();
  });

  testWidgets('screens render in dark', (tester) async {
    await _runScreens(tester, 'dark');
  });

  testWidgets('screens render in light', (tester) async {
    await _runScreens(tester, 'light');
  });
}
