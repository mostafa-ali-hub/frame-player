/// Playlist detail: ordered videos, drag reorder, shuffle, repeat.
///
/// Reordering uses Flutter's [ReorderableListView] and persists the
/// new order in one transaction (see PlaylistDao.reorderEntries).
/// Shuffle / repeat apply to playback of this playlist.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/widgets/widgets.dart';

class PlaylistDetailPage extends ConsumerWidget {
  const PlaylistDetailPage({required this.playlistId, super.key});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<PlaylistDetail> detail =
        ref.watch(_playlistDetailProvider(playlistId));
    final String title = playlistId == 'smart_favorites'
        ? l10n.smartFavorites
        : playlistId == 'smart_unfinished'
            ? l10n.smartUnfinished
            : detail.maybeWhen(
                data: (PlaylistDetail d) => d.playlist.name,
                orElse: () => l10n.playlists,
              );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.shuffle),
            tooltip: l10n.shuffle,
            onPressed: detail.maybeWhen(
              data: (PlaylistDetail d) => d.videos.isEmpty
                  ? null
                  : () => _playAll(context, d.videos, shuffle: true),
              orElse: () => null,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.play_arrow),
            tooltip: l10n.play,
            onPressed: detail.maybeWhen(
              data: (PlaylistDetail d) => d.videos.isEmpty
                  ? null
                  : () => _playAll(context, d.videos),
              orElse: () => null,
            ),
          ),
        ],
      ),
      body: detail.when(
        data: (PlaylistDetail d) {
          if (d.videos.isEmpty) {
            return EmptyState(
              icon: Icons.playlist_play,
              title: title,
              body: l10n.emptyPlaylist,
            );
          }
          return ReorderableListView.builder(
            itemCount: d.videos.length,
            onReorderItem: (int oldIndex, int newIndex) =>
                _reorder(ref, d, oldIndex, newIndex),
            itemBuilder: (BuildContext context, int index) {
              final Video video = d.videos[index];
              return VideoListTile(
                key: ValueKey<String>(video.id),
                video: video,
                onTap: () => _playAll(
                  context,
                  d.videos,
                  startIndex: index,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      tooltip: l10n.removeFromPlaylist,
                      onPressed: () async {
                        await ref
                            .read(playlistRepositoryProvider)
                            .removeVideo(playlistId, video.id);
                      },
                    ),
                    const Icon(Icons.drag_handle),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, StackTrace s) => Center(
          child: Text(l10n.error_database),
        ),
      ),
    );
  }

  void _playAll(
    BuildContext context,
    List<Video> videos, {
    bool shuffle = false,
    int startIndex = 0,
  }) {
    final List<Video> queue = List<Video>.from(videos);
    if (shuffle) queue.shuffle(Random());
    if (queue.isEmpty) return;
    final Video first = queue[startIndex];
    context.push(
      '/player',
      extra: PlayerArgs(
        videoId: first.id,
        queueVideoIds: queue.map((Video v) => v.id).toList(),
      ),
    );
  }

  Future<void> _reorder(
    WidgetRef ref,
    PlaylistDetail detail,
    int oldIndex,
    int newIndex,
  ) async {
    // onReorderItem already adjusts newIndex for the removed item.
    final List<Video> videos = List<Video>.from(detail.videos);
    final Video moved = videos.removeAt(oldIndex);
    videos.insert(newIndex, moved);
    await ref.read(playlistRepositoryProvider).reorder(
          playlistId,
          videos.map((Video v) => v.id).toList(),
        );
  }
}

class PlaylistDetail {
  const PlaylistDetail({required this.playlist, required this.videos});

  final Playlist playlist;
  final List<Video> videos;
}

final _playlistDetailProvider =
    FutureProvider.autoDispose.family<PlaylistDetail, String>(
  (Ref ref, String playlistId) async {
    final playlistsRepo = ref.watch(playlistRepositoryProvider);
    final videosRepo = ref.watch(videoRepositoryProvider);

    // Smart collections are computed, not stored.
    if (playlistId == 'smart_favorites') {
      final List<Video> videos = await playlistsRepo.smartFavorites();
      return PlaylistDetail(
        playlist: Playlist(
          id: playlistId,
          name: 'Favorites',
          createdAt: DateTime.fromMillisecondsSinceEpoch(0),
          isSmart: true,
          videoIds: videos.map((Video v) => v.id).toList(),
        ),
        videos: videos,
      );
    }
    if (playlistId == 'smart_unfinished') {
      final List<Video> videos = await playlistsRepo.smartUnfinished();
      return PlaylistDetail(
        playlist: Playlist(
          id: playlistId,
          name: 'Unfinished',
          createdAt: DateTime.fromMillisecondsSinceEpoch(0),
          isSmart: true,
          videoIds: videos.map((Video v) => v.id).toList(),
        ),
        videos: videos,
      );
    }

    final List<Playlist> all = await playlistsRepo.all();
    final Playlist playlist = all.firstWhere(
      (Playlist p) => p.id == playlistId,
      orElse: () => Playlist(
        id: playlistId,
        name: '',
        createdAt: DateTime.now(),
      ),
    );
    final List<String> ids =
        await playlistsRepo.entryVideoIds(playlistId);
    final List<Video> videos = <Video>[];
    for (final String id in ids) {
      final Video? video = await videosRepo.byId(id);
      if (video != null) videos.add(video);
    }
    return PlaylistDetail(playlist: playlist, videos: videos);
  },
);
