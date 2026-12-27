/// Home screen, approved redesign.
///
/// One continue card, then three folder rows. No "open file" bar, no recent
/// grid: the library lives behind the folder rows.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/core/design/app_tokens.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/router/app_router.dart';
import 'package:frame/core/theme/app_colors.dart';
import 'package:frame/core/utils/format.dart';
import 'package:frame/core/widgets/widgets.dart';
import 'package:frame/features/home/presentation/providers/home_provider.dart';
import 'package:frame/l10n/app_localizations.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<Video>> continueWatching =
        ref.watch(continueWatchingProvider);
    final AsyncValue<List<VideoFolder>> folders = ref.watch(foldersProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.page,
        title: Row(
          children: <Widget>[
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: l10n.settings,
              onPressed: () => context.push('/settings'),
            ),
            IconButton(
              icon: const Icon(Icons.grid_view),
              tooltip: l10n.library,
              onPressed: () => context.push('/library'),
            ),
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: l10n.search,
              onPressed: () => context.push('/search'),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.page),
            child: Text(
              l10n.appTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(continueWatchingProvider);
          ref.invalidate(foldersProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.s,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: <Widget>[
            continueWatching.when(
              data: (List<Video> videos) => videos.isEmpty
                  ? const SizedBox.shrink()
                  : _ContinueCard(
                      video: videos.first,
                      onTap: () => context.push(
                        '/player',
                        extra: PlayerArgs(videoId: videos.first.id),
                      ),
                    ),
              loading: () => const SizedBox(height: 180),
              error: (Object error, StackTrace stack) =>
                  const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.library,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppSpacing.m),
            folders.when(
              data: (List<VideoFolder> items) => Column(
                children: <Widget>[
                  for (final VideoFolder folder in items.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.m),
                      child: _FolderRow(folder: folder),
                    ),
                ],
              ),
              loading: () => const SizedBox(height: 200),
              error: (Object error, StackTrace stack) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Continue card: thumbnail, amber play disc at the trailing edge, title and
/// meta beside it, progress along the bottom edge of the thumbnail.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.video, required this.onTap});

  final Video video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          l10n.continueWatching,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.m),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.thumbnail),
                  child: SizedBox(
                    width: 148,
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          VideoThumbnailImage(video: video),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: LinearProgressIndicator(
                              value: video.progressFraction,
                              minHeight: 3,
                              backgroundColor: const Color(0x33000000),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        displayName(video.name),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${formatDuration(video.duration)} • '
                        '${(video.progressFraction * 100).round()}%',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: AppColors.onPrimary,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One folder row: tile, name, source path, count and total duration.
class _FolderRow extends StatelessWidget {
  const _FolderRow({required this.folder});

  final VideoFolder folder;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: () => context.push('/library'),
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.m),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadii.thumbnail),
              ),
              child: Icon(
                Icons.folder_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (folderSourceLabel(folder.uri).isNotEmpty)
                    Text(
                      folderSourceLabel(folder.uri),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${folder.videoCount} فيديو • '
                    '${formatDuration(folder.totalDuration)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
