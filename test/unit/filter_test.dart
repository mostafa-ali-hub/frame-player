import 'package:flutter_test/flutter_test.dart';
import 'package:frame/core/data/mappers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/features/library/presentation/providers/library_provider.dart';

Video _video({
  required String id,
  required String name,
  int durationMs = 60000,
  int sizeBytes = 1000,
  bool favorite = false,
  int progressMs = 0,
}) {
  return Video(
    id: id,
    uri: 'content://example/$id',
    name: name,
    duration: Duration(milliseconds: durationMs),
    sizeBytes: sizeBytes,
    addedAt: DateTime(2026, 12, 20),
    isFavorite: favorite,
    progressMs: progressMs,
  );
}

void main() {
  group('filterVideos', () {
    final List<Video> videos = <Video>[
      _video(id: '1', name: 'أحمد — الدرس الأول.mp4', durationMs: 60000),
      _video(id: '2', name: 'Lesson Two.mkv', durationMs: 300000, sizeBytes: 5000000),
      _video(id: '3', name: 'مدرسة اللغة.webm', durationMs: 10000, sizeBytes: 500),
    ];

    test('empty query returns all', () {
      expect(filterVideos(videos, '').length, 3);
    });

    test('Arabic query matches normalized name', () {
      final List<Video> result = filterVideos(videos, 'احمد');
      expect(result.map((Video v) => v.id), <String>['1']);
    });

    test('teh marbuta query matches heh spelling', () {
      final List<Video> result = filterVideos(videos, 'مدرسه');
      expect(result.map((Video v) => v.id), <String>['3']);
    });

    test('duration filter', () {
      final List<Video> result = filterVideos(
        videos,
        '',
        minDurationMs: 30000,
        maxDurationMs: 120000,
      );
      expect(result.map((Video v) => v.id), <String>['1']);
    });

    test('size filter', () {
      final List<Video> result = filterVideos(
        videos,
        '',
        minSizeBytes: 2000,
      );
      expect(result.map((Video v) => v.id), <String>['2']);
    });

    test('format filter', () {
      final List<Video> result = filterVideos(videos, '', formats: <String>['mkv']);
      expect(result.map((Video v) => v.id), <String>['2']);
    });
  });

  group('applyLibraryState', () {
    final List<Video> videos = <Video>[
      _video(id: 'b', name: 'Bravo.mp4', durationMs: 10000, sizeBytes: 2000),
      _video(id: 'a', name: 'Alpha.mp4', durationMs: 90000, sizeBytes: 1000, favorite: true),
      _video(id: 'c', name: 'Charlie.mp4', durationMs: 50000, sizeBytes: 3000, progressMs: 25000),
    ];

    test('sorts by name', () {
      final List<Video> out = applyLibraryState(
        videos,
        const LibraryUiState(sort: LibrarySort.name),
      );
      expect(out.map((Video v) => v.id), <String>['a', 'b', 'c']);
    });

    test('sorts by duration descending', () {
      final List<Video> out = applyLibraryState(
        videos,
        const LibraryUiState(sort: LibrarySort.duration),
      );
      expect(out.map((Video v) => v.id), <String>['a', 'c', 'b']);
    });

    test('onlyFavorites keeps favorites', () {
      final List<Video> out = applyLibraryState(
        videos,
        const LibraryUiState(onlyFavorites: true),
      );
      expect(out.map((Video v) => v.id), <String>['a']);
    });

    test('onlyUnfinished keeps partially watched', () {
      final List<Video> out = applyLibraryState(
        videos,
        const LibraryUiState(onlyUnfinished: true),
      );
      expect(out.map((Video v) => v.id), <String>['c']);
    });

    test('format filter keeps matching extension', () {
      final List<Video> out = applyLibraryState(
        videos,
        const LibraryUiState(formatFilter: 'mp4'),
      );
      expect(out.length, 3);
    });
  });
}
