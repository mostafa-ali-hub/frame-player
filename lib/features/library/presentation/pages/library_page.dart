/// Video Library screen (sketch page 9).
///
/// Grid / list layouts, sorting, format filter, favorites and
/// unfinished filters, video info and contextual actions.
/// Pagination: the list is built lazily (ListView/GridView builders)
/// so large libraries stay smooth.
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/constants/app_constants.dart';
import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/utils/format.dart';
import 'package:frame/core/widgets/widgets.dart';
import 'package:frame/features/library/presentation/providers/library_provider.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final LibraryUiState ui = ref.watch(libraryControllerProvider);
    final AsyncValue<List<Video>> videosAsync =
        ref.watch(_libraryVideosProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.library),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: l10n.watchHistory,
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: Icon(
              ui.layout == LibraryLayout.grid
                  ? Icons.view_list
                  : Icons.grid_view,
            ),
            tooltip: ui.layout == LibraryLayout.grid
                ? l10n.listView
                : l10n.gridView,
            onPressed: () => ref
                .read(libraryControllerProvider.notifier)
                .toggleLayout(),
          ),
          PopupMenuButton<LibrarySort>(
            icon: const Icon(Icons.sort),
            tooltip: l10n.sortBy,
            onSelected: (LibrarySort sort) => ref
                .read(libraryControllerProvider.notifier)
                .setSort(sort),
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<LibrarySort>>[
              PopupMenuItem<LibrarySort>(
                value: LibrarySort.name,
                child: Text(l10n.sortName),
              ),
              PopupMenuItem<LibrarySort>(
                value: LibrarySort.dateAdded,
                child: Text(l10n.sortDate),
              ),
              PopupMenuItem<LibrarySort>(
                value: LibrarySort.duration,
                child: Text(l10n.sortDuration),
              ),
              PopupMenuItem<LibrarySort>(
                value: LibrarySort.size,
                child: Text(l10n.sortSize),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          _FilterChips(ui: ui),
          Expanded(
            child: videosAsync.when(
              data: (List<Video> videos) {
                final List<Video> shown = applyLibraryState(videos, ui);
                if (shown.isEmpty) {
                  return EmptyState(
                    icon: Icons.video_library_outlined,
                    title: l10n.emptyLibraryTitle,
                    body: l10n.emptyLibraryBody,
                    actionLabel: l10n.addFolder,
                    onAction: () => context.go('/folders'),
                  );
                }
                if (ui.layout == LibraryLayout.grid) {
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (BuildContext context, int index) {
                      final Video video = shown[index];
                      return VideoGridCard(
                        video: video,
                        onTap: () => _openPlayer(context, video),
                        onLongPress: () =>
                            _showContextMenu(context, ref, video),
                      );
                    },
                  );
                }
                return ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Video video = shown[index];
                    return VideoListTile(
                      video: video,
                      onTap: () => _openPlayer(context, video),
                      onLongPress: () =>
                          _showContextMenu(context, ref, video),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (Object e, StackTrace s) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(l10n.error_database),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          ref.invalidate(_libraryVideosProvider),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openPlayer(BuildContext context, Video video) {
    context.push('/player', extra: PlayerArgs(videoId: video.id));
  }

  Future<void> _showContextMenu(
    BuildContext context,
    WidgetRef ref,
    Video video,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String? choice = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.play_arrow),
                title: Text(l10n.play),
                onTap: () => Navigator.of(context).pop('play'),
              ),
              ListTile(
                leading: Icon(
                  video.isFavorite
                      ? Icons.favorite
                      : Icons.favorite_border,
                ),
                title: Text(
                  video.isFavorite
                      ? l10n.unmarkFavorite
                      : l10n.markFavorite,
                ),
                onTap: () => Navigator.of(context).pop('favorite'),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(l10n.videoInfo),
                onTap: () => Navigator.of(context).pop('info'),
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: Text(l10n.addToPlaylist),
                onTap: () => Navigator.of(context).pop('playlist'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.removeFromIndex),
                onTap: () => Navigator.of(context).pop('remove'),
              ),
            ],
          ),
        );
      },
    );
    if (choice == null || !context.mounted) return;
    final videos = ref.read(videoRepositoryProvider);
    switch (choice) {
      case 'play':
        _openPlayer(context, video);
      case 'favorite':
        await videos.setFavorite(video.id, !video.isFavorite);
      case 'info':
        _showVideoInfo(context, video);
      case 'playlist':
        _showAddToPlaylist(context, ref, video);
      case 'remove':
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(l10n.removeFromIndex),
            content: Text(l10n.removeFromIndexConfirm),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.delete),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          try {
            await videos.removeFromIndex(video.id);
          } on Object catch (e) {
            if (context.mounted) {
              showFailureSnackBar(context, failureFromException(e));
            }
          }
        }
    }
  }

  void _showVideoInfo(BuildContext context, Video video) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.videoInfo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _InfoRow(l10n.fileName, video.name),
            _InfoRow(l10n.duration, formatDuration(video.duration)),
            _InfoRow(l10n.fileSize, formatFileSize(video.sizeBytes)),
            _InfoRow(
              l10n.resolution,
              formatResolution(video.width, video.height),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  void _showAddToPlaylist(
    BuildContext context,
    WidgetRef ref,
    Video video,
  ) {
    // Implemented in the Playlists feature; the sheet lists playlists
    // and adds the video to the chosen one.
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) {
        return _AddToPlaylistSheet(video: video);
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _FilterChips extends ConsumerWidget {
  const _FilterChips({required this.ui});

  final LibraryUiState ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final LibraryController controller =
        ref.read(libraryControllerProvider.notifier);
    // A bounded horizontal list keeps the row inside its own viewport, so the
    // leading chip is never clipped at the screen edge in either direction, and
    // the directional padding follows RTL.
    // A wrapping row rather than a horizontal scroller: every chip stays fully
    // visible in both directions, nothing is ever clipped at the screen edge.
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          FilterChip(
            label: Text(l10n.all),
            selected: ui.formatFilter == null,
            onSelected: (_) => controller.setFormatFilter(null),
          ),
          const SizedBox(width: 8),
          for (final String format in AppConstants.videoExtensions)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilterChip(
                label: Text(format.toUpperCase()),
                selected: ui.formatFilter == format,
                onSelected: (bool selected) => controller.setFormatFilter(
                  selected ? format : null,
                ),
              ),
            ),
          FilterChip(
            label: Text(l10n.favorites),
            selected: ui.onlyFavorites,
            onSelected: controller.setOnlyFavorites,
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(l10n.smartUnfinished),
            selected: ui.onlyUnfinished,
            onSelected: controller.setOnlyUnfinished,
          ),
        ],
      ),
    );
  }
}

class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({required this.video});

  final Video video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<Playlist>> playlistsAsync =
        ref.watch(_playlistChoicesProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.addToPlaylist,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            playlistsAsync.when(
              data: (List<Playlist> playlists) {
                final List<Playlist> editable = playlists
                    .where((Playlist p) => !p.isSmart)
                    .toList();
                if (editable.isEmpty) {
                  return Text(l10n.emptyPlaylist);
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (final Playlist playlist in editable)
                      ListTile(
                        leading: const Icon(Icons.playlist_play),
                        title: Text(playlist.name),
                        onTap: () async {
                          await ref
                              .read(playlistRepositoryProvider)
                              .addVideo(playlist.id, video.id);
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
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
          ],
        ),
      ),
    );
  }
}

final StreamProvider<List<Video>> _libraryVideosProvider =
    StreamProvider<List<Video>>((Ref ref) {
  return ref.watch(videoRepositoryProvider).watchAll();
});

final StreamProvider<List<Playlist>> _playlistChoicesProvider =
    StreamProvider<List<Playlist>>((Ref ref) {
  return ref.watch(playlistRepositoryProvider).watchAll();
});
