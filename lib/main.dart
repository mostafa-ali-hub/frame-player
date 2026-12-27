import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/app.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/player/player_events.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Native -> Dart event channel (player state, errors, tracks, PiP).
  PlayerEventsApi.setUp(FramePlayerEvents());

  // Allow both orientations; the player locks orientation itself
  // when the user picks portrait / landscape.
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Edge-to-edge display; the player toggles immersive mode itself.
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
  );

  runApp(
    const ProviderScope(
      child: FrameApp(),
    ),
  );
}
