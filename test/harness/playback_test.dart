// Playback controls, driven through the real controller and the real page.
//
// The engine on the far side of the Pigeon channel is a stand-in (see
// frame_harness.dart); everything above it is the app's own code.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frame/core/player/player_state.dart';

import 'frame_harness.dart';

const List<VideoSeed> _library = <VideoSeed>[
  VideoSeed(id: 'v0', name: 'one.mp4', durationMs: 600000),
  VideoSeed(id: 'v1', name: 'two.mp4', durationMs: 300000),
  VideoSeed(id: 'v2', name: 'three.mp4', durationMs: 900000),
];

void main() {
  setUpAll(loadFrameFonts);

  testWidgets('play and pause cross the boundary once each',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _library);
    await h.open('v0');
    expect(h.state.isPlaying, isTrue);

    h.engine.clearCalls();
    await h.controller.togglePlayPause();
    await h.pump();
    expect(h.state.isPlaying, isFalse);
    expect(h.engine.callsTo('pause'), hasLength(1));

    await h.controller.togglePlayPause();
    await h.pump();
    expect(h.state.isPlaying, isTrue);
    expect(h.engine.callsTo('play'), hasLength(1));

    await h.teardown();
  });

  testWidgets('seek forward, backward, and past the end',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _library);
    await h.open('v0');
    await h.controller.seekTo(const Duration(seconds: 30));
    await h.pump();

    await h.controller
        .seekBy(const Duration(seconds: 10));
    await h.pump();
    expect(h.engine.callsTo('seekTo').last, 'seekTo(40000)');

    await h.controller
        .seekBy(const Duration(seconds: -10));
    await h.pump();
    expect(h.engine.callsTo('seekTo').last, 'seekTo(30000)');

    // Past the end: the engine clamps to the duration, and the controller must
    // never show a position beyond it.
    await h.controller
        .seekTo(const Duration(seconds: 9999));
    await h.pump();
    expect(h.state.position.inMilliseconds,
        lessThanOrEqualTo(h.state.duration.inMilliseconds));

    // Before the start.
    await h.controller
        .seekBy(const Duration(seconds: -9999));
    await h.pump();
    expect(h.state.position, Duration.zero);

    await h.teardown();
  });

  testWidgets('speed and pitch correction reach the engine',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _library);
    await h.open('v0');

    await h.controller.setSpeed(1.5);
    await h.pump();
    expect(h.engine.callsTo('setSpeed').last, 'setSpeed(1.5)');
    expect(h.state.speed, 1.5);

    await h.controller
        .setPitchCorrection(false);
    await h.pump();
    expect(h.engine.callsTo('setPitchCorrection').last,
        'setPitchCorrection(false)');
    expect(h.state.pitchCorrection, isFalse);

    await h.teardown();
  });

  testWidgets('audio only off never touches the player',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _library);
    await h.open('v0');
    // The default is off, and off means the engine is not called at all: this
    // is the path that played in 1.3.0.
    expect(h.engine.callsTo('setAudioOnly'), isEmpty);

    await h.controller
        .setAudioOnly(true);
    await h.pump();
    expect(h.engine.callsTo('setAudioOnly').last, 'setAudioOnly(true)');

    await h.controller
        .setAudioOnly(false);
    await h.pump();
    expect(h.engine.callsTo('setAudioOnly').last, 'setAudioOnly(false)');

    await h.teardown();
  });

  testWidgets('aspect ratio cycles through the modes', (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _library);
    await h.open('v0');
    final Set<String> seen = <String>{};
    for (int i = 0; i < 6; i++) {
      await h.controller.cycleAspect();
      await h.pump();
      seen.add(h.state.aspectMode);
      expect(h.engine.aspectMode, h.state.aspectMode,
          reason: 'the engine and the state must agree on the aspect mode');
    }
    expect(seen.length, greaterThan(1));
    await h.teardown();
  });

  testWidgets('controls show, auto-hide, and stay hidden when locked',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _library);
    await h.open('v0');

    h.controller.showControls();
    await h.pump();
    expect(h.state.controlsVisible, isTrue);

    // The auto-hide timer is 4 seconds.
    await h.pump(4200);
    expect(h.state.controlsVisible, isFalse);

    h.controller.showControls();
    await h.pump();
    expect(h.state.controlsVisible, isTrue);

    await h.controller.toggleLock();
    await h.pump();
    expect(h.state.isLocked, isTrue);
    h.controller.showControls();
    await h.pump();
    expect(h.state.controlsVisible, isFalse,
        reason: 'a locked player does not bring the chrome back');

    await h.teardown();
  });

  testWidgets('a video reopens at its saved position',
      (WidgetTester tester) async {
    final Harness h = await startFrame(
      tester,
      videos: const <VideoSeed>[
        VideoSeed(id: 'r0', name: 'resume.mp4', resumeMs: 30000),
      ],
    );
    await h.open('r0');
    expect(h.engine.callsTo('loadQueue').single, contains('+30000'));
    expect(h.state.position.inSeconds, 30);
    await h.teardown();
  });
}
