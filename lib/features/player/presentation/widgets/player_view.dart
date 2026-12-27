/// Native video surface (AndroidView embedding the ExoPlayer PlayerView).
///
/// The native side owns a single ExoPlayer instance (PlayerService).
/// This widget only hosts its surface; all control flows through the
/// Pigeon [PlayerApi]. Subtitles are rendered natively by Media3's
/// SubtitleView inside the PlayerView — the Dart overlay never draws
/// subtitle text itself.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Platform view type registered by MainActivity (Kotlin).
const String kPlayerViewType = 'com.frame.player/player_view';

class NativePlayerView extends StatelessWidget {
  const NativePlayerView({super.key});

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      // Frame is Android-only; on any other platform show a clear
      // message instead of crashing.
      return const Center(
        child: Icon(Icons.ondemand_video, size: 64),
      );
    }
    return const AndroidView(
      viewType: kPlayerViewType,
      layoutDirection: TextDirection.ltr,
      creationParamsCodec: StandardMessageCodec(),
    );
  }
}
