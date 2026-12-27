// Test harness for Frame.
//
// It drives the real app: the real widgets, the real router, the real
// PlayerController, the real Drift database and the real settings store. The
// only thing that is not the app is the far side of the Pigeon boundary: there
// is no Android device in this environment, so `FakeEngine` answers the
// `PlayerApi` channel and behaves like the Kotlin engine does (queue, position,
// clamping, speed, tracks). Every call that crosses that boundary is recorded,
// so a test can assert both on the controller's state and on what the app
// actually asked the player to do.
//
// Nothing in lib/ is stubbed, mocked or replaced.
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
import 'package:frame/core/di/app_providers.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/player/player_controller.dart';
import 'package:frame/core/player/player_state.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/router/app_shell.dart';

/// One video in the seeded library.
class VideoSeed {
  const VideoSeed({
    required this.id,
    required this.name,
    this.durationMs = 600000,
    this.resumeMs,
  });

  final String id;
  final String name;
  final int durationMs;
  final int? resumeMs;

  String get uri => 'content://com.android.externalstorage.documents/document/'
      'primary%3AMovies%2F$name';
}

/// Stand-in for the Kotlin engine at the Pigeon boundary.
///
/// It keeps the state the real engine keeps (playing, position, duration,
/// speed, volume, repeat mode, aspect mode, queue and index) and clamps seeks
/// the way ExoPlayer does. [calls] records every method that crossed the
/// boundary, in order, with its arguments.
class FakeEngine {
  FakeEngine({this.durations = const <String, int>{}});

  /// uri -> duration in ms, so getState can report a real duration.
  final Map<String, int> durations;

  bool playing = false;
  int positionMs = 0;
  int durationMs = 600000;
  double speed = 1.0;
  double volume = 1.0;
  String repeatMode = 'off';
  String aspectMode = 'fit';
  bool pitchCorrection = true;
  bool audioOnly = false;
  double brightness = -1;
  List<String> queue = <String>[];
  int index = 0;
  int? abStart;
  int? abEnd;
  bool pip = false;
  bool released = false;
  String? externalSubtitleUri;

  /// Every call that crossed the boundary: "method(args)".
  final List<String> calls = <String>[];

  List<String> callsTo(String method) => calls
      .where((String c) => c.startsWith('$method('))
      .toList(growable: false);

  void clearCalls() => calls.clear();

  Map<String, Object?> stateMap() => <String, Object?>{
        'isPlaying': playing,
        'positionMs': positionMs,
        'durationMs': durationMs,
        'bufferedMs': positionMs,
        'speed': speed,
        'volume': volume,
        'repeatMode': repeatMode,
        'isBuffering': false,
        'hasNext': index < queue.length - 1,
        'hasPrevious': index > 0,
      };

  void install() {
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const StandardMessageCodec codec = StandardMessageCodec();

    void reply(String channel, Object? Function(List<Object?> args) handler) {
      messenger.setMockMessageHandler(
        channel,
        (ByteData? message) async {
          final Object? decoded = codec.decodeMessage(message);
          final List<Object?> args =
              decoded is List<Object?> ? decoded : <Object?>[];
          final Object? result = handler(args);
          return codec.encodeMessage(<Object?>[result]);
        },
      );
    }

    const String prefix = 'dev.flutter.pigeon.frame.PlayerApi.';

    reply('${prefix}loadQueue', (List<Object?> args) {
      final List<Object?> uris = (args[0] as List<Object?>?) ?? <Object?>[];
      final int startIndex = (args[1] as int?) ?? 0;
      final int startMs = (args[2] as int?) ?? 0;
      calls.add('loadQueue(${uris.join('|')}@$startIndex+$startMs)');
      queue = uris.cast<String>();
      index = startIndex.clamp(0, queue.isEmpty ? 0 : queue.length - 1);
      positionMs = startMs;
      durationMs = durations[queue.isEmpty ? '' : queue[index]] ?? durationMs;
      playing = true;
      return null;
    });

    reply('${prefix}play', (_) {
      calls.add('play()');
      playing = true;
      return null;
    });

    reply('${prefix}pause', (_) {
      calls.add('pause()');
      playing = false;
      return null;
    });

    reply('${prefix}seekTo', (List<Object?> args) {
      final int target = (args[0] as int?) ?? 0;
      calls.add('seekTo($target)');
      positionMs = target.clamp(0, durationMs);
      return null;
    });

    reply('${prefix}setSpeed', (List<Object?> args) {
      calls.add('setSpeed(${args[0]})');
      speed = (args[0] as num).toDouble();
      return null;
    });

    reply('${prefix}setVolume', (List<Object?> args) {
      calls.add('setVolume(${args[0]})');
      volume = (args[0] as num).toDouble();
      return null;
    });

    reply('${prefix}setPitchCorrection', (List<Object?> args) {
      calls.add('setPitchCorrection(${args[0]})');
      pitchCorrection = args[0] == true;
      return null;
    });

    reply('${prefix}setAudioOnly', (List<Object?> args) {
      calls.add('setAudioOnly(${args[0]})');
      audioOnly = args[0] == true;
      return null;
    });

    reply('${prefix}setAspectMode', (List<Object?> args) {
      calls.add('setAspectMode(${args[0]})');
      aspectMode = '${args[0]}';
      return null;
    });

    reply('${prefix}setRepeatMode', (List<Object?> args) {
      calls.add('setRepeatMode(${args[0]})');
      repeatMode = '${args[0]}';
      return null;
    });

    reply('${prefix}setAbLoop', (List<Object?> args) {
      calls.add('setAbLoop(${args[0]},${args[1]})');
      abStart = args[0] as int?;
      abEnd = args[1] as int?;
      return null;
    });

    reply('${prefix}selectTrack', (List<Object?> args) {
      calls.add('selectTrack(${args[0]})');
      return null;
    });

    reply('${prefix}loadExternalSubtitle', (List<Object?> args) {
      calls.add('loadExternalSubtitle(${args[0]})');
      externalSubtitleUri = '${args[0]}';
      return null;
    });

    reply('${prefix}setNativeSubtitleVisible', (List<Object?> args) {
      calls.add('setNativeSubtitleVisible(${args[0]})');
      return null;
    });

    reply('${prefix}setScreenBrightness', (List<Object?> args) {
      calls.add('setScreenBrightness(${args[0]})');
      brightness = (args[0] as num).toDouble();
      return null;
    });

    reply('${prefix}setRefreshRateMatch', (List<Object?> args) {
      calls.add('setRefreshRateMatch(${args[0]})');
      return null;
    });

    reply('${prefix}setScreenshotProtection', (List<Object?> args) {
      calls.add('setScreenshotProtection(${args[0]})');
      return null;
    });

    reply('${prefix}getState', (_) => stateMap());

    reply('${prefix}getTracks', (_) => <Object?>[]);

    reply('${prefix}next', (_) {
      calls.add('next()');
      if (index < queue.length - 1) {
        index++;
        positionMs = 0;
        durationMs = durations[queue[index]] ?? durationMs;
      }
      return null;
    });

    reply('${prefix}previous', (_) {
      calls.add('previous()');
      if (index > 0) {
        index--;
        positionMs = 0;
        durationMs = durations[queue[index]] ?? durationMs;
      }
      return null;
    });

    reply('${prefix}enterPip', (_) {
      calls.add('enterPip()');
      pip = true;
      return null;
    });

    reply('${prefix}release', (_) {
      calls.add('release()');
      released = true;
      playing = false;
      return null;
    });

    // Storage boundary: nothing here touches the file system.
    const String storage = 'dev.flutter.pigeon.frame.StorageApi.';
    reply('${storage}findSidecarSubtitle', (_) => null);
    reply('${storage}readTextFile', (_) => '');
    reply('${storage}hasPersistedPermission', (_) => false);
    reply('${storage}pickSubtitleFile', (_) => null);
    reply('${storage}pickFolder', (_) => null);
    reply('${storage}pickVideoFiles', (_) => <Object?>[]);
    reply('${storage}listVideosInFolder', (_) => <Object?>[]);
    reply('${storage}getDocumentInfo', (_) => null);
    reply('${storage}releasePermission', (_) => null);

    const String thumbs = 'dev.flutter.pigeon.frame.ThumbnailApi.';
    reply('${thumbs}getThumbnail', (_) => '');
    reply('${thumbs}cacheSizeBytes', (_) => 0);
    reply('${thumbs}setCacheLimitBytes', (_) => null);
    reply('${thumbs}clearCache', (_) => null);

    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter/platform_views'),
      (MethodCall call) async =>
          call.method == 'create' ? <String, Object?>{'textureId': 0} : null,
    );
  }
}

/// A running app under test.
class Harness {
  Harness({
    required this.tester,
    required this.db,
    required this.engine,
    required this.container,
    required this.router,
  });

  final WidgetTester tester;
  final AppDatabase db;
  final FakeEngine engine;
  final ProviderContainer container;

  PlayerUiState get state => container.read(playerControllerProvider);

  PlayerController get controller =>
      container.read(playerControllerProvider.notifier);

  /// Captured once: the player route lives on the root navigator, so the shell
  /// is not in the tree while it is open.
  final GoRouter router;

  /// Opens the player on [videoId] with an optional queue (a folder's order).
  Future<void> open(
    String videoId, {
    List<String> queue = const <String>[],
  }) async {
    router.push(
      '/player',
      extra: PlayerArgs(videoId: videoId, queueVideoIds: queue),
    );
    await pump(600);
  }

  Future<void> pump([int ms = 120]) async {
    await tester.pump(Duration(milliseconds: ms));
  }

  /// Backgrounds the app the way the system does when the screen locks.
  Future<void> background() async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await pump(200);
  }

  Future<void> foreground() async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pump(200);
  }

  /// Unmounts the app and flushes Drift's stream-close timers.
  Future<void> teardown() async {
    router.go('/home');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<void> loadFrameFonts() async {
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

/// Pumps the real app with a real in-memory database.
Future<Harness> startFrame(
  WidgetTester tester, {
  required List<VideoSeed> videos,
  String theme = 'dark',
  String language = 'ar',
  bool resumeOnOpen = true,
}) async {
  tester.view.physicalSize = const Size(393, 852) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
  final DateTime now = DateTime.now();

  Future<void> setting(String key, String value) => db.into(db.settings).insert(
        SettingsCompanion.insert(key: key, value: value, updatedAt: now),
      );
  await setting('theme_mode', theme);
  await setting('language_code', language);
  await setting('resume_on_open', resumeOnOpen.toString());

  for (final VideoSeed v in videos) {
    await db.into(db.videos).insert(
          VideosCompanion.insert(
            id: v.id,
            uri: v.uri,
            name: v.name,
            durationMs: Value(v.durationMs),
            sizeBytes: const Value(1048576),
            width: const Value(1920),
            height: const Value(1080),
            addedAt: now,
          ),
        );
    if (v.resumeMs != null) {
      await db.into(db.resumePositions).insert(
            ResumePositionsCompanion.insert(
              videoId: v.id,
              positionMs: v.resumeMs!,
              updatedAt: now,
            ),
          );
    }
  }

  final FakeEngine engine = FakeEngine(
    durations: <String, int>{
      for (final VideoSeed v in videos) v.uri: v.durationMs,
    },
  );
  engine.install();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: const FrameApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();

  final ProviderContainer container = ProviderScope.containerOf(
    tester.element(find.byType(AppShell)),
  );

  return Harness(
    tester: tester,
    db: db,
    engine: engine,
    container: container,
    router: GoRouter.of(tester.element(find.byType(AppShell))),
  );
}
