/// Playlists screen (sketch page 12).
///
/// User playlists plus the two smart collections (Favorites and
/// Unfinished) — computed, never edited by hand.
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/widgets/widgets.dart';

class PlaylistsPage extends ConsumerWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<Playlist>> playlists =
        ref.watch(_playlistsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.playlists)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createPlaylist(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l10n.createPlaylist),
      ),
      body: playlists.when(
        data: (List<Playlist> items) {
          return ListView(
            children: <Widget>[
              _SmartTile(
                icon: Icons.favorite,
                title: l10n.smartFavorites,
                onTap: () =>
                    context.push('/playlist/smart_favorites'),
              ),
              _SmartTile(
                icon: Icons.history,
                title: l10n.smartUnfinished,
                onTap: () =>
                    context.push('/playlist/smart_unfinished'),
              ),
              const Divider(),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.emptyPlaylist,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                  ),
                ),
              for (final Playlist playlist in items)
                ListTile(
                  leading: Icon(
                    playlist.isSmart
                        ? Icons.auto_awesome
                        : Icons.playlist_play,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(playlist.name),
                  subtitle: Text(
                    l10n.videosCount(playlist.videoIds.length),
                  ),
                  trailing: playlist.isSmart
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (String choice) => _onMenu(
                            context,
                            ref,
                            playlist,
                            choice,
                          ),
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(
                              value: 'rename',
                              child: Text(l10n.rename),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text(l10n.deletePlaylist),
                            ),
                          ],
                        ),
                  onTap: () =>
                      context.push('/playlist/${playlist.id}'),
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

  Future<void> _createPlaylist(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextEditingController controller = TextEditingController();
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.createPlaylist),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.playlistNameHint),
          textInputAction: TextInputAction.done,
          onSubmitted: (String value) =>
              Navigator.of(context).pop(value),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(controller.text),
            child: Text(l10n.create),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      await ref.read(playlistRepositoryProvider).create(name);
    } on Object catch (e) {
      if (context.mounted) {
        showFailureSnackBar(context, failureFromException(e));
      }
    }
  }

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
    String choice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final repo = ref.read(playlistRepositoryProvider);
    switch (choice) {
      case 'rename':
        final TextEditingController controller =
            TextEditingController(text: playlist.name);
        final String? name = await showDialog<String>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(l10n.rename),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration:
                  InputDecoration(hintText: l10n.playlistNameHint),
              onSubmitted: (String value) =>
                  Navigator.of(context).pop(value),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(controller.text),
                child: Text(l10n.save),
              ),
            ],
          ),
        );
        if (name != null && name.trim().isNotEmpty) {
          await repo.rename(playlist.id, name);
        }
      case 'delete':
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(l10n.deletePlaylist),
            content: Text(l10n.deletePlaylistConfirm),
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
          await repo.delete(playlist.id);
        }
    }
  }
}

final StreamProvider<List<Playlist>> _playlistsProvider =
    StreamProvider<List<Playlist>>((Ref ref) {
  return ref.watch(playlistRepositoryProvider).watchAll();
});

class _SmartTile extends StatelessWidget {
  const _SmartTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
