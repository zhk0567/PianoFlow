import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/models/song.dart';
import '../../shared/piano_flow_log.dart';
import '../../shared/theme/app_theme.dart';
import '../shell/shell_world_tokens.dart';
import 'album_cover_art.dart';
import 'library_repository.dart';
import 'user_import_store.dart';
import 'user_library_store.dart';

/// Mockup-faithful album card: left spine + scenic cover + badges / title.
class RecordAlbumCard extends ConsumerWidget {
  const RecordAlbumCard({super.key, required this.song});

  final SongSummary song;

  Color get _spine => song.isOmrDraft
      ? D03VinylTokens.spineDraft
      : song.isFormalScore
          ? D03VinylTokens.spineFormal
          : const Color(0xFF5A6A7A);

  String get _spineLabel => switch (song.scoreKind) {
        ScoreKind.omrDraft => 'OMR草稿',
        ScoreKind.formal => '正式谱',
        ScoreKind.simplified => '简编谱',
        ScoreKind.userImport => '自导入',
      };

  Color get _diffBadge {
    switch (song.difficulty) {
      case 1:
        return const Color(0xFF3D8A5A);
      case 2:
        return const Color(0xFFC9A227);
      case 3:
        return const Color(0xFFC07040);
      default:
        return const Color(0xFF8A5050);
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除自导入？'),
        content: Text(
          '将删除「${song.title}」及其本地 JSON / MusicXML。曲库打包曲目不受影响。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await UserImportStore().deleteUserScore(song.id);
      await ref.read(userLibraryProvider.notifier).forgetSong(song.id);
      ref.invalidate(catalogProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已删除「${song.title}」')),
      );
    } catch (e, st) {
      pianoFlowLog('Library', 'delete userImport failed: $e\n$st');
      if (!context.mounted) return;
      final msg = e is StateError ? e.message : '删除失败：$e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = ref.watch(userLibraryProvider).favorites.contains(song.id);
    final canDelete = song.isUserImport;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/practice/${song.id}'),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: fav
                    ? const Color(0x66C9A227)
                    : const Color(0x99000000),
                blurRadius: fav ? 20 : 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                Container(
                  width: 22,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(_spine, Colors.white, 0.18)!,
                        _spine,
                        Color.lerp(_spine, Colors.black, 0.25)!,
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Text(
                      _spineLabel,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: AlbumCoverArt(song: song),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _diffBadge.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            song.difficultyLabel,
                            style: AppTheme.body(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Material(
                              color: Colors.black.withValues(alpha: 0.35),
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: fav ? '取消收藏' : '收藏',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref
                                    .read(userLibraryProvider.notifier)
                                    .toggleFavorite(song.id),
                                icon: Icon(
                                  fav
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  color: fav
                                      ? const Color(0xFFE8B84A)
                                      : Colors.white70,
                                  size: fav ? 22 : 20,
                                ),
                              ),
                            ),
                            if (canDelete) ...[
                              const SizedBox(height: 2),
                              Material(
                                color: Colors.black.withValues(alpha: 0.35),
                                shape: const CircleBorder(),
                                child: IconButton(
                                  tooltip: '删除自导入',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      _confirmDelete(context, ref),
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.danger
                                        .withValues(alpha: 0.95),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              song.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                                color: Colors.white,
                              ).copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Color(0xE6000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 1),
                                  ),
                                  Shadow(
                                    color: Color(0x99000000),
                                    blurRadius: 3,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${song.artist} · ${song.bpm} BPM'
                              ' · ${song.scoreKindLabelDetail}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.88),
                              ).copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Color(0xCC000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Legacy name — same as [RecordAlbumCard].
class SongCard extends ConsumerWidget {
  const SongCard({super.key, required this.song});

  final SongSummary song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RecordAlbumCard(song: song);
  }
}
