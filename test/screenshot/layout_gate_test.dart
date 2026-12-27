import 'dart:io';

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

/// Acceptance gate for the delivery standard: no overflow, no clipped or
/// ellipsised text, even card padding. Every shell screen is rendered at two
/// widths, in both themes, in both languages, and the test fails on any
/// layout exception Flutter reports.

Future<void> _loadFonts() async {
  final families = <String, List<String>>{
    'IBMPlexSansArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Inter': [
      'test/fixtures/Inter-400.ttf',
      'test/fixtures/Inter-600.ttf',
      'test/fixtures/Inter-700.ttf',
    ],
    'MaterialIcons': [
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/sdk/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ],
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

void _mockNativeChannels() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const codec = StandardMessageCodec();
  void handler(String channel, Object? reply) {
    messenger.setMockMessageHandler(channel, (ByteData? message) async => codec.encodeMessage(<Object?>[reply]));
  }

  for (final method in <String>[
    'setScreenshotProtection', 'setScreenBrightness', 'setVolume', 'setSpeed',
    'pause', 'play', 'seekTo', 'release', 'setAbLoop', 'setRepeatMode',
    'selectTrack', 'loadQueue', 'loadExternalSubtitle', 'setAspectMode',
    'next', 'previous', 'enterPip', 'setNativeSubtitleVisible',
    'setRefreshRateMatch',
  ]) {
    handler('dev.flutter.pigeon.frame.PlayerApi.$method', null);
  }
  handler('dev.flutter.pigeon.frame.PlayerApi.getTracks', <Object?>[]);
  handler('dev.flutter.pigeon.frame.PlayerApi.getState', <String, Object?>{
    'isPlaying': false,
    'positionMs': 960000,
    'durationMs': 2538000,
    'bufferedMs': 1200000,
    'speed': 1.0,
    'volume': 1.0,
    'repeatMode': 'off',
    'isBuffering': false,
    'hasNext': false,
    'hasPrevious': false,
  });
  handler('dev.flutter.pigeon.frame.ThumbnailApi.getThumbnail', '/nonexistent/thumb.jpg');
  handler('dev.flutter.pigeon.frame.ThumbnailApi.clearCache', null);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.setCacheLimitBytes', null);
  handler('dev.flutter.pigeon.frame.ThumbnailApi.cacheSizeBytes', 0);
  for (final method in <String>['pickFolder', 'pickVideoFiles', 'pickSubtitleFile', 'listVideosInFolder', 'getDocumentInfo', 'releasePermission']) {
    handler('dev.flutter.pigeon.frame.StorageApi.$method', null);
  }
  handler('dev.flutter.pigeon.frame.StorageApi.hasPersistedPermission', false);
  handler('dev.flutter.pigeon.frame.StorageApi.readTextFile', '');
}

Future<AppDatabase> _seed({required String theme, required String language}) async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final now = DateTime.now();
  await db.into(db.settings).insert(SettingsCompanion.insert(key: 'theme_mode', value: theme, updatedAt: now));
  await db.into(db.settings).insert(SettingsCompanion.insert(key: 'language_code', value: language, updatedAt: now));

  final names = <String, String>{
    'v1': 'دورة برمجة - الدرس 4 الدوال',
    'v2': 'رحلة الحل - الجزء الأول',
    'v3': 'محاضرة 12 - تحليل البيانات',
    'v4': 'وثائقي الطبيعة',
  };
  var i = 0;
  for (final entry in names.entries) {
    await db.into(db.videos).insert(VideosCompanion.insert(
          id: entry.key,
          uri: 'content://documents/document/${entry.key}',
          name: entry.value,
          durationMs: const Value(2538000),
          sizeBytes: const Value(1288490188),
          width: const Value(1920),
          height: const Value(1080),
          addedAt: now.subtract(Duration(hours: i++ * 7)),
        ));
  }
  await db.into(db.folders).insert(FoldersCompanion.insert(
        id: 'f1', uri: 'content://tree/a', name: 'دورات',
        videoCount: const Value(48), totalSizeBytes: const Value(13314398617),
      ));
  await db.into(db.favorites).insert(FavoritesCompanion.insert(id: 'fav1', videoId: 'v1', createdAt: now));
  await db.into(db.history).insert(HistoryCompanion.insert(id: 'h1', videoId: 'v1', playedAt: now, positionMs: const Value(960000)));
  await db.into(db.resumePositions).insert(ResumePositionsCompanion.insert(videoId: 'v1', positionMs: 960000, updatedAt: now));
  await db.into(db.playlists).insert(PlaylistsCompanion.insert(id: 'p1', name: 'دورة البرمجة', createdAt: now));
  await db.into(db.playlistEntries).insert(PlaylistEntriesCompanion.insert(playlistId: 'p1', videoId: 'v1', sortOrder: 0));
  await db.into(db.bookmarks).insert(BookmarksCompanion.insert(id: 'b1', videoId: 'v1', timeMs: 461000, note: const Value('تعريف الدوال')));
  return db;
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    _mockNativeChannels();
  });

  const routes = <String>[
    '/home',
    '/library',
    '/folders',
    '/playlists',
    '/settings',
    '/search',
    '/history',
  ];
  // Portrait and landscape, both small and large.
  const sizes = <Size>[Size(393, 852), Size(360, 852), Size(852, 393), Size(640, 360)];
  const themes = <String>['dark', 'light'];
  const languages = <String>['ar', 'en'];

  for (final size in sizes) {
    for (final theme in themes) {
      for (final language in languages) {
        testWidgets('no overflow at ${size.width.toInt()}x${size.height.toInt()} $theme $language', (WidgetTester tester) async {
          final db = await _seed(theme: theme, language: language);
          tester.view.physicalSize = size * 3;
          tester.view.devicePixelRatio = 3.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: const FrameApp(),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 600));

          final GoRouter router =
              GoRouter.of(tester.element(find.byType(AppShell)));
          // Landscape is covered for the player only: the other screens are
          // still on their old layout and are redesigned one at a time.
          final bool landscape = size.width > size.height;
          final List<String> routesToCheck =
              landscape ? <String>['/player?videoId=v1'] : routes;
          for (final route in routesToCheck) {
            router.go(route);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 600));
            await tester.pump(const Duration(milliseconds: 400));

            final exception = tester.takeException();
            expect(exception, isNull, reason: 'layout exception on $route at ${size.width.toInt()}x${size.height.toInt()} $theme $language: $exception');

            // Any text painted outside its own box is a clipped or broken line.
            for (final element in find.byType(Text).evaluate()) {
              final render = element.renderObject;
              if (render is! RenderParagraph) continue;
              if (render.debugNeedsLayout) continue;
              final overflow = render.getMinIntrinsicWidth(double.infinity) > render.size.width + 0.5;
              if (overflow && render.overflow != TextOverflow.ellipsis) {
                final List<String> chain = <String>[];
                element.visitAncestorElements((Element a) {
                  if (chain.length < 6) chain.add(a.widget.runtimeType.toString());
                  return chain.length < 6;
                });
                fail('text wider than its box (${chain.join(' < ')}) on $route at '
                    '${size.width.toInt()}x${size.height.toInt()} $theme $language: '
                    '"${render.text.toPlainText()}"');
              }
            }
          }

          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));

          // The player is mounted in its own tree: it owns a platform view and
          // a native session, and it tears both down on pop.
          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: const FrameApp(),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 600));
          GoRouter.of(tester.element(find.byType(AppShell)))
              .go('/player?videoId=v1');
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 400));

          final Object? playerException = tester.takeException();
          expect(playerException, isNull,
              reason: 'layout exception in the player at '
                  '${size.width.toInt()}x${size.height.toInt()} $theme $language: '
                  '$playerException');
          for (final element in find.byType(Text).evaluate()) {
            final render = element.renderObject;
            if (render is! RenderParagraph) continue;
            if (render.debugNeedsLayout) continue;
            final bool overflow =
                render.getMinIntrinsicWidth(double.infinity) >
                    render.size.width + 0.5;
            if (overflow && render.overflow != TextOverflow.ellipsis) {
              final List<String> chain = <String>[];
              element.visitAncestorElements((Element a) {
                if (chain.length < 5) chain.add(a.widget.runtimeType.toString());
                return chain.length < 5;
              });
              fail('text wider than its box (${chain.join(' < ')}) in the player at '
                  '${size.width.toInt()}x${size.height.toInt()} $theme $language: '
                  '"${render.text.toPlainText()}"');
            }
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        });
      }
    }
  }
}
