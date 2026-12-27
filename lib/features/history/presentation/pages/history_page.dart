/// Watch history: what was played, how far it got, and a way back in.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/domain/repositories/repositories.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/widgets/widgets.dart';

final FutureProvider<List<Video>> historyVideosProvider =
    FutureProvider<List<Video>>((Ref ref) async {
  final VideoRepository repo = ref.watch(videoRepositoryProvider);
  return repo.recentlyPlayed(limit: 50);
});

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<Video>> history = ref.watch(historyVideosProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.watchHistory,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(overflow: TextOverflow.ellipsis),
        ),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.clearHistory,
            onPressed: () async {
              await ref.read(videoRepositoryProvider).clearHistory();
              ref.invalidate(historyVideosProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.historyCleared)),
                );
              }
            },
          ),
        ],
      ),
      body: history.when(
        data: (List<Video> videos) {
          if (videos.isEmpty) {
            return EmptyState(
              icon: Icons.history,
              title: l10n.watchHistoryEmpty,
              body: l10n.watchHistoryEmpty,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: videos.length,
            separatorBuilder: (BuildContext context, int index) =>
                const Divider(height: 1),
            itemBuilder: (BuildContext context, int index) {
              final Video video = videos[index];
              return VideoListTile(
                video: video,
                onTap: () => context.push(
                  '/player',
                  extra: PlayerArgs(videoId: video.id),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) =>
            Center(child: Text(l10n.error_database)),
      ),
    );
  }
}
