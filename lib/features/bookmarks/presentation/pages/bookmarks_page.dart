/// Bookmarks & Learning Mode screen (sketch page 15).
///
/// Per-video view: timestamp bookmarks with notes, jump-to-bookmark,
/// course progress (watched fraction of the video), and learning notes.
/// Opened from the player (videoId set) or from Home (all videos with
/// bookmarks).
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/utils/format.dart';
import 'package:frame/core/widgets/widgets.dart';

class BookmarksPage extends ConsumerWidget {
  const BookmarksPage({this.videoId, super.key});

  final String? videoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    if (videoId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.bookmarks)),
        body: _AllBookmarksList(),
      );
    }

    final AsyncValue<Video?> videoAsync =
        ref.watch(_videoProvider(videoId!));
    final AsyncValue<List<Bookmark>> bookmarksAsync =
        ref.watch(_bookmarksProvider(videoId!));
    final AsyncValue<List<VideoNote>> notesAsync =
        ref.watch(_notesProvider(videoId!));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookmarks)),
      body: videoAsync.when(
        data: (Video? video) {
          if (video == null) {
            return EmptyState(
              icon: Icons.bookmark_outline,
              title: l10n.noBookmarks,
              body: l10n.noBookmarks,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _CourseProgress(video: video),
              const SizedBox(height: 16),
              Text(
                l10n.bookmarks,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              bookmarksAsync.when(
                data: (List<Bookmark> marks) {
                  if (marks.isEmpty) {
                    return Text(l10n.noBookmarks);
                  }
                  return Column(
                    children: <Widget>[
                      for (final Bookmark mark in marks)
                        _BookmarkTile(
                          bookmark: mark,
                          onJump: () => context.push(
                            '/player',
                            extra: PlayerArgs(videoId: video.id),
                          ),
                          onDelete: () async {
                            await ref
                                .read(bookmarkRepositoryProvider)
                                .deleteBookmark(mark.id);
                          },
                        ),
                    ],
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (Object e, StackTrace s) =>
                    Text(l10n.error_database),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.learningMode,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              notesAsync.when(
                data: (List<VideoNote> notes) {
                  if (notes.isEmpty) return Text(l10n.noNotes);
                  return Column(
                    children: <Widget>[
                      for (final VideoNote note in notes)
                        ListTile(
                          leading: const Icon(Icons.note_alt_outlined),
                          title: Text(note.text),
                          subtitle: Text(
                            formatDuration(
                              Duration(milliseconds: note.timeMs),
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await ref
                                  .read(bookmarkRepositoryProvider)
                                  .deleteNote(note.id);
                            },
                          ),
                        ),
                    ],
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (Object e, StackTrace s) =>
                    Text(l10n.error_database),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, StackTrace s) => Center(
          child: Text(l10n.error_database),
        ),
      ),
    );
  }
}

class _CourseProgress extends StatelessWidget {
  const _CourseProgress({required this.video});

  final Video video;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double fraction = video.progressFraction;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.courseProgress,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: fraction, minHeight: 6),
            const SizedBox(height: 8),
            Text(
              '${(fraction * 100).round()}% • '
              '${formatDuration(Duration(milliseconds: video.progressMs))} / '
              '${formatDuration(video.duration)}',
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile({
    required this.bookmark,
    required this.onJump,
    required this.onDelete,
  });

  final Bookmark bookmark;
  final VoidCallback onJump;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: const Icon(Icons.bookmark),
      title: Text(
        formatDuration(Duration(milliseconds: bookmark.timeMs)),
      ),
      subtitle:
          bookmark.note.isEmpty ? null : Text(bookmark.note),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextButton(
            onPressed: onJump,
            child: Text(l10n.jumpToBookmark),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _AllBookmarksList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<Video>> videosAsync =
        ref.watch(_videosWithBookmarksProvider);
    return videosAsync.when(
      data: (List<Video> videos) {
        if (videos.isEmpty) {
          return EmptyState(
            icon: Icons.bookmark_outline,
            title: l10n.noBookmarks,
            body: l10n.noBookmarks,
          );
        }
        return ListView.builder(
          itemCount: videos.length,
          itemBuilder: (BuildContext context, int index) {
            final Video video = videos[index];
            return VideoListTile(
              video: video,
              onTap: () => context.push(
                '/bookmarks?videoId=${video.id}',
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object e, StackTrace s) => Center(
        child: Text(l10n.error_database),
      ),
    );
  }
}

final _videoProvider = FutureProvider.family<Video?, String>(
  (Ref ref, String id) => ref.watch(videoRepositoryProvider).byId(id),
);

final _bookmarksProvider = FutureProvider.family<List<Bookmark>, String>(
  (Ref ref, String videoId) =>
      ref.watch(bookmarkRepositoryProvider).bookmarksFor(videoId),
);

final _notesProvider = FutureProvider.family<List<VideoNote>, String>(
  (Ref ref, String videoId) =>
      ref.watch(bookmarkRepositoryProvider).notesFor(videoId),
);

final FutureProvider<List<Video>> _videosWithBookmarksProvider =
    FutureProvider<List<Video>>((Ref ref) async {
  final List<Video> all =
      await ref.watch(videoRepositoryProvider).all();
  final bookmarksRepo = ref.watch(bookmarkRepositoryProvider);
  final List<Video> out = <Video>[];
  for (final Video video in all) {
    final List<Bookmark> marks =
        await bookmarksRepo.bookmarksFor(video.id);
    if (marks.isNotEmpty) out.add(video);
  }
  return out;
});
