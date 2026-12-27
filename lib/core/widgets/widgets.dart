/// Shared presentation widgets.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frame/core/di/database_providers.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/errors/failures.dart';
import 'package:frame/core/theme/app_colors.dart';
import 'package:frame/core/utils/format.dart';

/// Shows a failure as a SnackBar with a localized, friendly message.
/// Never shows raw stack traces or technical details.
void showFailureSnackBar(BuildContext context, Failure failure) {
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  final String message = failureMessage(l10n, failure);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

/// The localized, user-facing text for a [Failure].
String failureMessage(AppLocalizations l10n, Failure failure) {
  return switch (failure.messageKey) {
    'error_unsupported_codec' => l10n.error_unsupported_codec,
    'error_corrupt_file' => l10n.error_corrupt_file,
    'error_decoder_init_failed' => l10n.error_decoder_init_failed,
    'error_hardware_decoder_failed' => l10n.error_hardware_decoder_failed,
    'error_audio_output_changed' => l10n.error_audio_output_changed,
    'error_playback_unknown' => l10n.error_playback_unknown,
    'error_file_unavailable' => l10n.error_file_unavailable,
    'error_permission_revoked' => l10n.error_permission_revoked,
    'error_storage_full' => l10n.error_storage_full,
    'error_subtitle_invalid' => l10n.error_subtitle_invalid,
    'error_database' => l10n.error_database,
    'error_platform' => l10n.error_platform,
    'error_playlist_name_empty' => l10n.error_playlist_name_empty,
    _ => l10n.error_playback_unknown,
  };
}

/// Empty state used by Home / Library / Folders / Playlists.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                size: 44,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Section header with a title and an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.onSeeAll,
    this.seeAllLabel,
    super.key,
  });

  final String title;
  final VoidCallback? onSeeAll;
  final String? seeAllLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: Text(seeAllLabel ?? ''),
            ),
        ],
      ),
    );
  }
}

/// A video thumbnail loaded from the native thumbnail cache.
/// Falls back to a dark placeholder with a play glyph when no frame
/// is available (corrupt file, still generating, etc.).
class VideoThumbnailImage extends ConsumerWidget {
  const VideoThumbnailImage({
    required this.video,
    this.width,
    this.height,
    this.borderRadius = 12,
    super.key,
  });

  final Video video;
  final double? width;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Future<String?> thumbnailFuture = ref
        .watch(thumbnailServiceProvider)
        .thumbnailFor(video.uri);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.darkSurface,
        child: FutureBuilder<String?>(
          future: thumbnailFuture,
          builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
            final String? path = snapshot.data;
            if (path != null) {
              return Image.file(
                File(path),
                fit: BoxFit.cover,
                width: width,
                height: height,
                errorBuilder:
                    (BuildContext context, Object e, StackTrace? s) =>
                        const _ThumbnailPlaceholder(),
              );
            }
            return const _ThumbnailPlaceholder();
          },
        ),
      ),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.movie_outlined,
        size: 32,
        color: Colors.white24,
      ),
    );
  }
}

/// Grid card: thumbnail, duration badge, progress bar, name.
class VideoGridCard extends StatelessWidget {
  const VideoGridCard({
    required this.video,
    required this.onTap,
    this.onLongPress,
    this.progress = 0,
    super.key,
  });

  final Video video;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Watched fraction, 0-1. Drawn over the thumbnail when above zero.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      button: true,
      label: video.name,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: VideoThumbnailImage(video: video),
                ),
                if (!video.isAvailable)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.link_off,
                        color: Colors.white,
                      ),
                    ),
                  ),
                PositionedDirectional(
                  bottom: 6,
                  end: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      formatDuration(video.duration),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (video.progressFraction > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: LinearProgressIndicator(
                  value: video.progressFraction,
                  minHeight: 3,
                  backgroundColor: theme.colorScheme.outlineVariant,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                video.name,
                style: theme.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// List row: thumbnail, name, duration + size + resolution.
class VideoListTile extends StatelessWidget {
  const VideoListTile({
    required this.video,
    required this.onTap,
    this.onLongPress,
    this.trailing,
    super.key,
  });

  final Video video;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String resolution =
        formatResolution(video.width, video.height);
    final String meta = <String>[
      formatDuration(video.duration),
      formatFileSize(video.sizeBytes),
      if (resolution.isNotEmpty) resolution,
    ].join(' • ');
    final bool watched = video.progressFraction >= 0.98;
    return Semantics(
      button: true,
      label: video.name,
      child: Opacity(
        opacity: watched ? 0.55 : 1,
        child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
        leading: SizedBox(
          width: 96,
          height: 54,
          child: VideoThumbnailImage(video: video),
        ),
        title: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                displayName(video.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (watched)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 8),
                child: Icon(Icons.check_circle, size: 18),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(meta),
            if (video.progressFraction > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: LinearProgressIndicator(
                  value: video.progressFraction,
                  minHeight: 3,
                  backgroundColor: theme.colorScheme.outlineVariant,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        trailing: trailing ??
            (video.isFavorite
                ? const Icon(Icons.favorite, color: AppColors.primary)
                : null),
        ),
      ),
    );
  }
}


/// A file name without its extension, for display.
String displayName(String name) {
  final int dot = name.lastIndexOf('.');
  if (dot <= 0) return name;
  return name.substring(0, dot);
}
