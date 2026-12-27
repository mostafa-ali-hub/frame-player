/// Bottom sheets for the player.
///
/// Speed and subtitles share one sheet: that is what keeps the bottom bar at
/// five actions. In landscape the same content splits into two columns so it
/// still fits without scrolling.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/player_tokens.dart';
import 'package:frame/core/domain/entities/entities.dart';
import 'package:frame/core/player/subtitle_cues.dart';
import 'package:frame/core/utils/format.dart';
import 'package:frame/l10n/app_localizations.dart';

class PlayerSettingsSheet extends StatelessWidget {
  const PlayerSettingsSheet({
    required this.speed,
    required this.onSpeed,
    required this.pitchCorrection,
    required this.onPitchCorrection,
    required this.subtitleTracks,
    required this.onSelectTrack,
    required this.onSubtitleOff,
    required this.onLoadExternalSubtitle,
    required this.primaryDelayMs,
    required this.onPrimaryDelay,
    required this.secondSubtitleName,
    required this.secondaryDelayMs,
    required this.onAddSecondSubtitle,
    required this.onClearSecondSubtitle,
    required this.onSecondaryDelay,
    required this.landscape,
    super.key,
  });

  final double speed;
  final ValueChanged<double> onSpeed;
  final bool pitchCorrection;
  final ValueChanged<bool> onPitchCorrection;
  final List<MediaTrack> subtitleTracks;
  final ValueChanged<String> onSelectTrack;
  final VoidCallback onSubtitleOff;
  final VoidCallback onLoadExternalSubtitle;
  final int primaryDelayMs;
  final ValueChanged<int> onPrimaryDelay;
  final String? secondSubtitleName;
  final int secondaryDelayMs;
  final VoidCallback onAddSecondSubtitle;
  final VoidCallback? onClearSecondSubtitle;
  final ValueChanged<int> onSecondaryDelay;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Widget speedSection = _section(
      title: l10n.speed,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: PlayerSizes.gapS,
            runSpacing: PlayerSizes.gapS,
            children: <Widget>[
              for (final double s in const <double>[
                0.5,
                0.75,
                1.0,
                1.25,
                1.5,
                2.0,
              ])
                _SpeedChip(
                  label: formatSpeed(s),
                  selected: (s - speed).abs() < 0.001,
                  onTap: () => onSpeed(s),
                ),
            ],
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            l10n.pitchCorrection,
            style: const TextStyle(
              fontSize: PlayerType.sheetRow,
              color: PlayerColors.onScrim,
            ),
          ),
          value: pitchCorrection,
          onChanged: onPitchCorrection,
          ),
        ),
      ],
    );

    final Widget subtitleSection = _section(
      title: l10n.subtitles,
      children: <Widget>[
        _SheetRow(
          icon: Icons.block,
          label: l10n.trackOff,
          selected: subtitleTracks.every((MediaTrack t) => !t.isSelected),
          onTap: onSubtitleOff,
        ),
        for (final MediaTrack track in subtitleTracks)
          _SheetRow(
            icon: Icons.subtitles_outlined,
            label: track.label,
            trailing: track.language,
            selected: track.isSelected,
            onTap: () => onSelectTrack(track.id),
          ),
        _SheetRow(
          icon: Icons.folder_open,
          label: l10n.loadExternalSubtitle,
          onTap: onLoadExternalSubtitle,
        ),
        _DelayRow(
          label: l10n.subtitleDelay,
          delayMs: primaryDelayMs,
          onChanged: onPrimaryDelay,
        ),
        _SheetRow(
          icon: Icons.layers_outlined,
          label: l10n.secondSubtitle,
          trailing: secondSubtitleName ?? l10n.secondSubtitleHint,
          selected: secondSubtitleName != null,
          onTap: onAddSecondSubtitle,
          onLongPress: onClearSecondSubtitle,
        ),
        if (secondSubtitleName != null)
          _DelayRow(
            label: l10n.secondSubtitleDelay,
            delayMs: secondaryDelayMs,
            onChanged: onSecondaryDelay,
          ),
      ],
    );

    return _SheetShell(
      child: landscape
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(child: speedSection),
                const SizedBox(width: PlayerSizes.gapXl),
                Expanded(child: subtitleSection),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                speedSection,
                const SizedBox(height: PlayerSizes.gapL),
                const Divider(color: PlayerColors.sheetDivider, height: 1),
                const SizedBox(height: PlayerSizes.gapM),
                subtitleSection,
              ],
            ),
    );
  }

  Widget _section({required String title, required List<Widget> children}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            color: PlayerColors.onScrim,
            fontSize: PlayerType.title,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: PlayerSizes.gapS),
        ...children,
      ],
    );
  }
}

/// Sleep timer: four durations plus the end of the video.
class PlayerSleepSheet extends StatelessWidget {
  const PlayerSleepSheet({
    required this.onMinutes,
    required this.onEndOfVideo,
    required this.onCancel,
    required this.active,
    super.key,
  });

  final ValueChanged<int> onMinutes;
  final VoidCallback onEndOfVideo;
  final VoidCallback onCancel;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.sleepTimer,
            style: const TextStyle(
              color: PlayerColors.onScrim,
              fontSize: PlayerType.title,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final int minutes in <int>[15, 30, 45, 60])
            _SheetRow(
              icon: Icons.timer_outlined,
              label: l10n.minutes(minutes),
              onTap: () => onMinutes(minutes),
            ),
          _SheetRow(
            icon: Icons.movie_filter_outlined,
            label: l10n.sleepEndOfVideo,
            onTap: onEndOfVideo,
          ),
          if (active)
            _SheetRow(
              icon: Icons.close,
              label: l10n.sleepTimerOff,
              onTap: onCancel,
            ),
        ],
      ),
    );
  }
}

/// Everything that does not fit in five bottom actions.
class PlayerMoreSheet extends StatelessWidget {
  const PlayerMoreSheet({
    required this.onPip,
    required this.onBookmark,
    required this.onNote,
    required this.onSleep,
    required this.onBookmarks,
    required this.onInfo,
    required this.onAspect,
    required this.onRotate,
    required this.onAudioTrack,
    required this.onNightMode,
    required this.audioOnly,
    required this.onAudioOnly,
    super.key,
  });

  final VoidCallback onPip;
  final VoidCallback onBookmark;
  final VoidCallback onNote;
  final VoidCallback onSleep;
  final VoidCallback onBookmarks;
  final VoidCallback onInfo;
  final VoidCallback onAspect;
  final VoidCallback onRotate;
  final VoidCallback onAudioTrack;
  final VoidCallback onNightMode;
  final bool audioOnly;
  final ValueChanged<bool> onAudioOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          secondary: const Icon(Icons.headphones_outlined),
          title: Text(
            AppLocalizations.of(context)!.audioOnly,
            style: const TextStyle(
              fontSize: PlayerType.sheetRow,
              color: PlayerColors.onScrim,
            ),
          ),
          subtitle: Text(
            AppLocalizations.of(context)!.audioOnlyHint,
            style: const TextStyle(
              fontSize: 12,
              color: PlayerColors.onScrimSecondary,
            ),
          ),
          value: audioOnly,
          onChanged: onAudioOnly,
          ),
        ),
          _SheetRow(
            icon: Icons.picture_in_picture_alt,
            label: l10n.pip,
            onTap: onPip,
          ),
          _SheetRow(
            icon: Icons.brightness_2_outlined,
            label: l10n.nightMode,
            onTap: onNightMode,
          ),
          _SheetRow(
            icon: Icons.aspect_ratio,
            label: l10n.aspectRatio,
            onTap: onAspect,
          ),
          _SheetRow(
            icon: Icons.screen_rotation,
            label: l10n.rotate,
            onTap: onRotate,
          ),
          _SheetRow(
            icon: Icons.audiotrack,
            label: l10n.audioTracks,
            onTap: onAudioTrack,
          ),
          _SheetRow(
            icon: Icons.bookmark_add_outlined,
            label: l10n.addBookmark,
            onTap: onBookmark,
          ),
          _SheetRow(
            icon: Icons.note_add_outlined,
            label: l10n.addNote,
            onTap: onNote,
          ),
          _SheetRow(
            icon: Icons.bedtime,
            label: l10n.sleepTimer,
            onTap: onSleep,
          ),
          _SheetRow(
            icon: Icons.bookmark_outline,
            label: l10n.bookmarks,
            onTap: onBookmarks,
          ),
          _SheetRow(
            icon: Icons.info_outline,
            label: l10n.videoInfo,
            onTap: onInfo,
          ),
        ],
      ),
    );
  }
}

class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: PlayerColors.sheetSurface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(PlayerSizes.sheetRadius),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          PlayerSizes.gapL,
          PlayerSizes.gapM,
          PlayerSizes.gapL,
          PlayerSizes.gapL,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: PlayerSizes.sheetHandleWidth,
                height: PlayerSizes.sheetHandleHeight,
                decoration: BoxDecoration(
                  color: PlayerColors.sheetDivider,
                  borderRadius: BorderRadius.circular(
                    PlayerSizes.sheetHandleHeight / 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: PlayerSizes.gapL),
            Flexible(child: SingleChildScrollView(child: child)),
          ],
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.icon,
    required this.label,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final String? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        height: PlayerSizes.touchMin,
        child: Row(
          children: <Widget>[
            Icon(
              icon,
              size: PlayerSizes.iconSmall,
              color: selected
                  ? PlayerColors.onScrim
                  : PlayerColors.onScrimSecondary,
            ),
            const SizedBox(width: PlayerSizes.gapM),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: PlayerColors.onScrim,
                  fontSize: PlayerType.sheetRow,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (trailing != null)
              Flexible(
                child: Text(
                  trailing!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: PlayerColors.onScrimSecondary,
                    fontSize: PlayerType.time,
                  ),
                ),
              ),
            if (selected) ...<Widget>[
              const SizedBox(width: PlayerSizes.gapS),
              const Icon(
                Icons.check,
                size: PlayerSizes.iconSmall,
                color: PlayerColors.onScrim,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DelayRow extends StatelessWidget {
  const _DelayRow({
    required this.label,
    required this.delayMs,
    required this.onChanged,
  });

  final String label;
  final int delayMs;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: PlayerSizes.touchMin,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PlayerColors.onScrim,
                fontSize: PlayerType.sheetRow,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove),
            color: PlayerColors.onScrim,
            tooltip: label,
            onPressed: () => onChanged(delayMs - 50),
          ),
          SizedBox(
            width: PlayerSizes.delayValueWidth,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                formatDelay(delayMs),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: const TextStyle(
                  color: PlayerColors.onScrim,
                  fontSize: PlayerType.sheetRow,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            color: PlayerColors.onScrim,
            tooltip: label,
            onPressed: () => onChanged(delayMs + 50),
          ),
        ],
      ),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  const _SpeedChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(PlayerSizes.chipRadius),
      child: Container(
        height: PlayerSizes.touchMin,
        constraints: const BoxConstraints(minWidth: PlayerSizes.chipMinWidth),
        padding: const EdgeInsets.symmetric(horizontal: PlayerSizes.gapM),
        decoration: BoxDecoration(
          color: selected ? PlayerColors.onScrim : Colors.transparent,
          borderRadius: BorderRadius.circular(PlayerSizes.chipRadius),
          border: Border.all(
            color: selected
                ? PlayerColors.onScrim
                : PlayerColors.sheetDivider,
          ),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: selected
                  ? PlayerColors.transportPrimaryForeground
                  : PlayerColors.onScrim,
              fontSize: PlayerType.chip,
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// Night mode: a further dim below the system brightness, off by default.
class PlayerNightSheet extends StatelessWidget {
  const PlayerNightSheet({
    required this.level,
    required this.onChanged,
    super.key,
  });

  final double level;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.nightMode,
            style: const TextStyle(
              color: PlayerColors.onScrim,
              fontSize: PlayerType.title,
              fontWeight: FontWeight.w600,
            ),
          ),
          Slider(
            value: level,
            divisions: 4,
            label: '${(level * 100).round()}%',
            onChanged: onChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                l10n.nightOff,
                style: const TextStyle(
                  color: PlayerColors.onScrimSecondary,
                  fontSize: PlayerType.time,
                ),
              ),
              Text(
                '${(level * 100).round()}%',
                style: const TextStyle(
                  color: PlayerColors.onScrim,
                  fontSize: PlayerType.time,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
