// Queue behaviour: next and previous inside one folder, the boundaries, and
// moving between folders.
import 'package:flutter_test/flutter_test.dart';

import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/player/player_state.dart';

import 'frame_harness.dart';

const List<VideoSeed> _folderA = <VideoSeed>[
  VideoSeed(id: 'a0', name: 'a-one.mp4'),
  VideoSeed(id: 'a1', name: 'a-two.mp4'),
  VideoSeed(id: 'a2', name: 'a-three.mp4'),
];

const List<VideoSeed> _folderB = <VideoSeed>[
  VideoSeed(id: 'b0', name: 'b-one.mp4'),
  VideoSeed(id: 'b1', name: 'b-two.mp4'),
];

void main() {
  setUpAll(loadFrameFonts);

  testWidgets('single file in the folder has no next and no previous',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);
    await h.open('a0', queue: const <String>['a0']);

    expect(h.state.queue, hasLength(1));
    expect(h.state.hasNext, isFalse);
    expect(h.state.hasPrevious, isFalse);

    await h.controller.next();
    await h.pump();
    await h.controller.previous();
    await h.pump();
    expect(h.state.video?.id, 'a0');
    expect(h.engine.callsTo('loadQueue'), hasLength(1),
        reason: 'next and previous on a single file must not reload it');
    await h.teardown();
  });

  testWidgets('first file has no previous, last file has no next',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);

    await h.open('a0', queue: const <String>['a0', 'a1', 'a2']);
    expect(h.state.hasPrevious, isFalse);
    await h.controller.previous();
    await h.pump();
    expect(h.state.video?.id, 'a0');

    await h.controller.next();
    await h.pump(300);
    await h.controller.next();
    await h.pump(300);
    expect(h.state.video?.id, 'a2',
        reason: 'two nexts from the first file land on the last file');
    expect(h.state.hasNext, isFalse);
    await h.controller.next();
    await h.pump();
    expect(h.state.video?.id, 'a2');

    await h.teardown();
  });

  testWidgets('next keeps the folder queue intact (BUG F-02)',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);
    await h.open('a0', queue: const <String>['a0', 'a1', 'a2']);
    expect(h.state.queue.map((Video v) => v.id).toList(),
        <String>['a0', 'a1', 'a2']);

    await h.controller.next();
    await h.pump(300);

    // Moving to the next file must not rewrite the queue: after one next the
    // queue is still the folder, and the current file is the second one.
    expect(h.state.video?.id, 'a1');
    expect(h.state.queue.map((Video v) => v.id).toList(),
        <String>['a0', 'a1', 'a2'],
        reason: 'the queue must stay the folder it was opened with');
    expect(h.state.queueIndex, 1);

    await h.teardown();
  });

  testWidgets('previous goes back to the file that was playing',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);
    await h.open('a0', queue: const <String>['a0', 'a1', 'a2']);

    await h.controller.next();
    await h.pump(300);
    expect(h.state.video?.id, 'a1');

    await h.controller.previous();
    await h.pump(300);
    expect(h.state.video?.id, 'a0',
        reason: 'previous from the second file goes back to the first');
    await h.teardown();
  });

  testWidgets('opening a video from the middle of the folder sets its index',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);
    await h.open('a1', queue: const <String>['a0', 'a1', 'a2']);

    expect(h.state.video?.id, 'a1');
    expect(h.state.queue.map((Video v) => v.id).toList(),
        <String>['a0', 'a1', 'a2']);
    expect(h.state.queueIndex, 1);
    expect(h.state.hasPrevious, isTrue);
    expect(h.state.hasNext, isTrue);

    // And the engine was told to start at the file's own place in the queue.
    expect(h.engine.callsTo('loadQueue').single, contains('@1+'));
    await h.teardown();
  });

  testWidgets('each video keeps its own position across navigation',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);
    await h.open('a0', queue: const <String>['a0', 'a1', 'a2']);

    await h.controller.seekTo(const Duration(seconds: 30));
    await h.pump();

    await h.controller.next();
    await h.pump(400);
    expect(h.state.video?.id, 'a1');
    expect(h.state.position, Duration.zero,
        reason: 'a file never watched starts at the beginning');

    // A file watched past five seconds restarts itself on previous, which is
    // the standard player behaviour and is kept on purpose.
    await h.controller.seekTo(const Duration(seconds: 90));
    await h.pump();
    await h.controller.previous();
    await h.pump(400);
    expect(h.state.video?.id, 'a1');
    expect(h.state.position, Duration.zero,
        reason: 'previous past five seconds restarts the current file');

    // Below five seconds it steps back, and the first file's own position comes
    // back with it.
    await h.controller.previous();
    await h.pump(400);
    expect(h.state.video?.id, 'a0');
    expect(h.state.position.inSeconds, 30,
        reason: 'going back restores the position of the first file');

    // The second file was restarted by the previous() above, so the position it
    // saved is zero: what the viewer last saw is what comes back.
    await h.controller.next();
    await h.pump(400);
    expect(h.state.video?.id, 'a1');
    expect(h.state.position, Duration.zero,
        reason: 'a file restarted with previous resumes from the restart');
    await h.teardown();
  });

  testWidgets('mixed navigation never duplicates or reorders the queue',
      (WidgetTester tester) async {
    final Harness h = await startFrame(tester, videos: _folderA);
    await h.open('a0', queue: const <String>['a0', 'a1', 'a2']);

    final List<String> steps = <String>['n', 'n', 'p', 'n', 'p', 'p', 'n', 'n'];
    for (final String step in steps) {
      if (step == 'n') {
        await h.controller.next();
      } else {
        await h.controller.previous();
      }
      await h.pump(250);
    }

    expect(h.state.queue.map((Video v) => v.id).toList(),
        <String>['a0', 'a1', 'a2'],
        reason: 'the queue is the folder, in folder order, after any navigation');
    expect(h.state.queue.toSet().length, h.state.queue.length,
        reason: 'no duplicated entries');
    expect(h.state.queueIndex, inInclusiveRange(0, 2));
    expect(h.state.video?.id,
        h.state.queue[h.state.queueIndex].id,
        reason: 'the current file is the one at the current index');
    await h.teardown();
  });

  testWidgets('moving to another folder opens that folder\'s queue',
      (WidgetTester tester) async {
    final Harness h = await startFrame(
      tester,
      videos: <VideoSeed>[..._folderA, ..._folderB],
    );
    await h.open('a0', queue: const <String>['a0', 'a1', 'a2']);
    await h.controller.next();
    await h.pump(300);

    // The library opens a video from another folder: new queue, new file.
    await h.open('b1', queue: const <String>['b0', 'b1']);
    expect(h.state.video?.id, 'b1');
    // The folder's own order, with the opened file at its place in it.
    expect(h.state.queue.map((Video v) => v.id).toList(),
        <String>['b0', 'b1'],
        reason: 'opening b1 from folder B must not duplicate it in the queue');
    expect(h.state.queueIndex, 1,
        reason: 'b1 is the second file of folder B');
    await h.teardown();
  });
}
