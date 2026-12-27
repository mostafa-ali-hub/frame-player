/// Folders screen (sketch page 10).
///
/// User-selected SAF folders with video counts and total size.
/// Add / remove / rescan / hide. Removing a folder never deletes
/// files — it only drops the folder reference (and its SAF permission).
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/player/generated/frame_api.g.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/exceptions.dart';
import 'package:frame/core/utils/format.dart';
import 'package:frame/core/widgets/widgets.dart';
import 'package:frame/features/home/presentation/providers/home_provider.dart';

class FoldersPage extends ConsumerWidget {
  const FoldersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<VideoFolder>> folders =
        ref.watch(foldersProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.folders),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.create_new_folder),
            tooltip: l10n.addFolder,
            onPressed: () => _addFolder(context, ref),
          ),
        ],
      ),
      body: folders.when(
        data: (List<VideoFolder> items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.folder_outlined,
              title: l10n.emptyLibraryTitle,
              body: l10n.emptyLibraryBody,
              actionLabel: l10n.addFolder,
              onAction: () => _addFolder(context, ref),
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (BuildContext context, int index) {
              final VideoFolder folder = items[index];
              return _FolderTile(folder: folder);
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

  Future<void> _addFolder(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(homeActionsProvider.notifier).addFolder();
    } on Object catch (e) {
      if (context.mounted) {
        showFailureSnackBar(context, failureFromException(e));
      }
    }
  }
}

class _FolderTile extends ConsumerWidget {
  const _FolderTile({required this.folder});

  final VideoFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: Icon(
        folder.hidden ? Icons.folder_off_outlined : Icons.folder,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(folder.name),
      subtitle: Text(
        '${l10n.videosCount(folder.videoCount)} • '
        '${l10n.totalSize}: ${formatFileSize(folder.totalSizeBytes)}'
        '${folder.hidden ? ' • ${l10n.hiddenFolder}' : ''}',
      ),
      trailing: PopupMenuButton<String>(
        onSelected: (String choice) =>
            _onMenu(context, ref, choice),
        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: 'rescan',
            child: Text(l10n.rescanFolder),
          ),
          PopupMenuItem<String>(
            value: 'hide',
            child: Text(
              folder.hidden ? l10n.showHiddenFolders : l10n.hiddenFolder,
            ),
          ),
          PopupMenuItem<String>(
            value: 'remove',
            child: Text(l10n.removeFolder),
          ),
        ],
      ),
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    String choice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final foldersRepo = ref.read(folderRepositoryProvider);
    final storage = ref.read(storageServiceProvider);
    switch (choice) {
      case 'rescan':
        try {
          final List<DocumentInfoMessage> docs =
              await storage.listVideosInFolder(folder.uri);
          int totalSize = 0;
          final videosRepo = ref.read(videoRepositoryProvider);
          int totalDuration = 0;
          for (final doc in docs) {
            totalSize += doc.sizeBytes;
            totalDuration += doc.durationMs;
            final Video? existing =
                await videosRepo.byUri(doc.uri);
            if (existing == null) {
              await videosRepo.indexVideo(storage.toVideo(doc));
            }
          }
          await foldersRepo.updateCounts(
            folder.id,
            videoCount: docs.length,
            totalSizeBytes: totalSize,
            totalDurationMs: totalDuration,
          );
        } on Object catch (e) {
          if (context.mounted) {
            showFailureSnackBar(context, failureFromException(e));
          }
        }
      case 'hide':
        await foldersRepo.setHidden(folder.id, !folder.hidden);
      case 'remove':
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(l10n.removeFolder),
            content: Text(l10n.removeFolderConfirm),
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
          await foldersRepo.removeFolder(folder.id);
          await storage.releasePermission(folder.uri);
        }
    }
  }
}
