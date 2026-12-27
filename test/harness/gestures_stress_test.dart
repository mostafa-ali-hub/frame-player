// Gestures, interruptions and stress: the paths a real thumb and a real
// Android system put the player through.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'frame_harness.dart';

const List<VideoSeed> _videos = <VideoSeed>[
  VideoSeed(id: 'g0', name: 'g-one.mp4'),
  VideoSeed(id: 'g1', name: 'g-two.mp4'),
  VideoSeed(id: 'g2', name: 'g-three.mp4'),
];

void main() {
  setUpAll(loadFrameFonts);

  testWidgets('a horizontal drag seeks', (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    await h.open('g0', queue: const <String>['g0', 'g1', 'g2']);
    await h.controller.seekTo(const Duration(seconds: 60));
    await h.pump();
    h.engine.clearCalls();

    final TestGesture drag =
        await tester.startGesture(const Offset(200, 420));
    await drag.moveBy(const Offset(160, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await drag.up();
    await tester.pump(const Duration(milliseconds: 200));

    expect(h.engine.callsTo('seekTo'), isNotEmpty,
        reason: 'a horizontal drag on the picture seeks');
    await h.teardown();
  });

  testWidgets('a vertical drag on the right half changes the volume',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    await h.open('g0');
    h.engine.clearCalls();

    final TestGesture drag =
        await tester.startGesture(const Offset(340, 420));
    await drag.moveBy(const Offset(0, -120));
    await tester.pump(const Duration(milliseconds: 16));
    await drag.up();
    await tester.pump(const Duration(milliseconds: 200));

    expect(h.engine.callsTo('setVolume'), isNotEmpty,
        reason: 'a vertical drag on the right half changes the volume');
    await h.teardown();
  });

  testWidgets('a vertical drag on the left half changes the brightness',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    await h.open('g0');
    h.engine.clearCalls();

    final TestGesture drag =
        await tester.startGesture(const Offset(60, 420));
    await drag.moveBy(const Offset(0, -120));
    await tester.pump(const Duration(milliseconds: 16));
    await drag.up();
    await tester.pump(const Duration(milliseconds: 200));

    expect(h.engine.callsTo('setScreenBrightness'), isNotEmpty,
        reason: 'a vertical drag on the left half changes the brightness');
    await h.teardown();
  });

  testWidgets('backgrounding pauses when audio only is off',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    await h.open('g0');
    expect(h.state.audioOnly, isFalse);
    h.engine.clearCalls();

    await h.background();
    expect(h.engine.callsTo('pause'), hasLength(1),
        reason: 'locking the screen stops playback by default');

    // With audio only on, the same event leaves it playing.
    await h.foreground();
    await h.controller.setAudioOnly(true);
    await h.pump();
    h.engine.clearCalls();
    await h.background();
    expect(h.engine.callsTo('pause'), isEmpty,
        reason: 'audio only keeps playing in the background');
    await h.teardown();
  });

  testWidgets('seek spam stays consistent with the engine',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    await h.open('g0');
    for (int i = 0; i < 40; i++) {
      await h.controller.seekBy(Duration(seconds: i.isEven ? 15 : -15));
      await h.pump(5);
    }
    await h.pump(400);
    expect(h.state.position.inMilliseconds,
        h.engine.positionMs,
        reason: 'after a burst of seeks the UI and the engine agree');
    expect(h.state.position.inMilliseconds, greaterThanOrEqualTo(0));
    expect(h.state.position.inMilliseconds,
        lessThanOrEqualTo(h.state.duration.inMilliseconds));
    await h.teardown();
  });

  testWidgets('open and close the player twenty times', (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    for (int i = 0; i < 20; i++) {
      await h.open(i.isEven ? 'g0' : 'g1', queue: const <String>['g0', 'g1', 'g2']);
      expect(h.state.video, isNotNull);
      h.router.pop();
      await h.pump(200);
    }
    // No timer or listener survives the last close: the harness would report a
    // pending timer at the end of the test if one did.
    await h.teardown();
  });

  testWidgets('rapid next taps do not corrupt the queue',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _videos);
    await h.open('g0', queue: const <String>['g0', 'g1', 'g2']);
    for (int i = 0; i < 5; i++) {
      await h.controller.next();
      await h.pump(40);
    }
    await h.pump(400);
    expect(h.state.queue.map((dynamic v) => v.id).toList(),
        <String>['g0', 'g1', 'g2'],
        reason: 'the queue is still the folder after five nexts');
    await h.teardown();
  });
}
