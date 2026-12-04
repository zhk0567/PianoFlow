import 'package:flutter/material.dart';

import '../../shared/models/song.dart';
import '../../shared/theme/app_theme.dart';
import 'mini_play_mode.dart';

/// 迷你播放行：播放/暂停只播示范音；「继续练习」才进跟弹页。
///
/// [embedded] = 嵌在 [ShellGlassDock] 玻璃岛内（无独立整宽白条）。
class VinylPlayerBar extends StatelessWidget {
  const VinylPlayerBar({
    super.key,
    required this.song,
    required this.onPlayPause,
    required this.onContinue,
    this.isPlaying = false,
    this.progress = 0,
    this.playMode = MiniPlayMode.sequential,
    this.onSeek,
    this.onSeekPreview,
    this.onPrevious,
    this.onNext,
    this.onCyclePlayMode,
    this.embedded = false,
  });

  final SongSummary song;
  final VoidCallback onPlayPause;
  final VoidCallback onContinue;
  final bool isPlaying;
  final double progress;
  final MiniPlayMode playMode;
  final ValueChanged<double>? onSeek;
  final ValueChanged<double>? onSeekPreview;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onCyclePlayMode;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (embedded) {
      return _EmbeddedNowPlaying(
        song: song,
        isPlaying: isPlaying,
        progress: progress,
        playMode: playMode,
        onPlayPause: onPlayPause,
        onContinue: onContinue,
        onSeek: onSeek,
        onSeekPreview: onSeekPreview,
        onPrevious: onPrevious,
        onNext: onNext,
        onCyclePlayMode: onCyclePlayMode,
      );
    }

    // Legacy full-width cream chrome (kept for non-dock callers).
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: _TransportRow(
            song: song,
            isPlaying: isPlaying,
            progress: progress,
            playMode: playMode,
            onPlayPause: onPlayPause,
            onContinue: onContinue,
            onSeek: onSeek,
            onSeekPreview: onSeekPreview,
            onPrevious: onPrevious,
            onNext: onNext,
            onCyclePlayMode: onCyclePlayMode,
            compact: false,
          ),
        ),
      ),
    );
  }
}

class _EmbeddedNowPlaying extends StatelessWidget {
  const _EmbeddedNowPlaying({
    required this.song,
    required this.isPlaying,
    required this.progress,
    required this.playMode,
    required this.onPlayPause,
    required this.onContinue,
    this.onSeek,
    this.onSeekPreview,
    this.onPrevious,
    this.onNext,
    this.onCyclePlayMode,
  });

  final SongSummary song;
  final bool isPlaying;
  final double progress;
  final MiniPlayMode playMode;
  final VoidCallback onPlayPause;
  final VoidCallback onContinue;
  final ValueChanged<double>? onSeek;
  final ValueChanged<double>? onSeekPreview;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onCyclePlayMode;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
          child: _TransportRow(
            song: song,
            isPlaying: isPlaying,
            progress: progress,
            playMode: playMode,
            onPlayPause: onPlayPause,
            onContinue: onContinue,
            onSeek: onSeek,
            onSeekPreview: onSeekPreview,
            onPrevious: onPrevious,
            onNext: onNext,
            onCyclePlayMode: onCyclePlayMode,
            compact: true,
          ),
        ),
        Divider(
          height: 1,
          thickness: 0.6,
          color: Colors.white.withValues(alpha: 0.35),
        ),
      ],
    );
  }
}

class _TransportRow extends StatelessWidget {
  const _TransportRow({
    required this.song,
    required this.isPlaying,
    required this.progress,
    required this.playMode,
    required this.onPlayPause,
    required this.onContinue,
    required this.compact,
    this.onSeek,
    this.onSeekPreview,
    this.onPrevious,
    this.onNext,
    this.onCyclePlayMode,
  });

  final SongSummary song;
  final bool isPlaying;
  final double progress;
  final MiniPlayMode playMode;
  final VoidCallback onPlayPause;
  final VoidCallback onContinue;
  final bool compact;
  final ValueChanged<double>? onSeek;
  final ValueChanged<double>? onSeekPreview;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onCyclePlayMode;

  @override
  Widget build(BuildContext context) {
    final playSize = compact ? 26.0 : 44.0;
    final playIcon = compact ? 16.0 : 28.0;
    final ctrlSize = compact ? 16.0 : 22.0;
    final meta = '${song.scoreKindLabel} · ${song.bpm} BPM';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SeekBar(
          progress: progress,
          compact: compact,
          onSeek: onSeek,
          onSeekPreview: onSeekPreview,
        ),
        SizedBox(height: compact ? 2 : 10),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      fontSize: compact ? 12 : 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      fontSize: compact ? 10 : 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (onCyclePlayMode != null)
              IconButton(
                onPressed: onCyclePlayMode,
                icon: Icon(playMode.icon),
                color: playMode == MiniPlayMode.sequential
                    ? AppColors.textMuted
                    : AppColors.accent,
                iconSize: ctrlSize,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.all(compact ? 2 : 8),
                constraints: compact
                    ? const BoxConstraints(minWidth: 24, minHeight: 24)
                    : null,
                tooltip: playMode.labelZh,
              ),
            if (onPrevious != null)
              IconButton(
                onPressed: onPrevious,
                icon: const Icon(Icons.skip_previous_rounded),
                color: AppColors.textSecondary,
                iconSize: compact ? 18 : 26,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.all(compact ? 1 : 8),
                constraints: compact
                    ? const BoxConstraints(minWidth: 24, minHeight: 24)
                    : null,
                tooltip: '上一首',
              ),
            Material(
              color: AppColors.accent.withValues(alpha: compact ? 0.16 : 0.12),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPlayPause,
                child: SizedBox(
                  width: playSize,
                  height: playSize,
                  child: Icon(
                    isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: AppColors.accent,
                    size: playIcon,
                  ),
                ),
              ),
            ),
            if (onNext != null)
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.skip_next_rounded),
                color: AppColors.textSecondary,
                iconSize: compact ? 18 : 26,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.all(compact ? 1 : 8),
                constraints: compact
                    ? const BoxConstraints(minWidth: 24, minHeight: 24)
                    : null,
                tooltip: '下一首',
              ),
            SizedBox(width: compact ? 2 : 8),
            FilledButton(
              onPressed: onContinue,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent.withValues(
                  alpha: compact ? 0.92 : 1,
                ),
                foregroundColor: AppColors.onAccent,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : 18,
                  vertical: compact ? 5 : 12,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(compact ? 16 : 22),
                ),
              ),
              child: Text(
                compact ? '继续练' : '继续练习',
                style: AppTheme.body(
                  fontSize: compact ? 11 : 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onAccent,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SeekBar extends StatelessWidget {
  const _SeekBar({
    required this.progress,
    required this.compact,
    this.onSeek,
    this.onSeekPreview,
  });

  final double progress;
  final bool compact;
  final ValueChanged<double>? onSeek;
  final ValueChanged<double>? onSeekPreview;

  @override
  Widget build(BuildContext context) {
    if (onSeek == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: progress.clamp(0, 1),
          minHeight: compact ? 2.5 : 3,
          backgroundColor: AppColors.surfaceAlt,
          color: AppColors.accent,
        ),
      );
    }

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: compact ? 2.5 : 3,
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: compact ? 5 : 6,
        ),
        overlayShape: RoundSliderOverlayShape(
          overlayRadius: compact ? 10 : 14,
        ),
        activeTrackColor: AppColors.accent,
        inactiveTrackColor: AppColors.surfaceAlt,
        thumbColor: AppColors.accent,
        overlayColor: AppColors.accent.withValues(alpha: 0.16),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      child: SizedBox(
        height: compact ? 14 : 22,
        child: Slider(
          value: progress.clamp(0.0, 1.0),
          onChanged: onSeekPreview ?? onSeek,
          onChangeEnd: onSeek,
        ),
      ),
    );
  }
}
