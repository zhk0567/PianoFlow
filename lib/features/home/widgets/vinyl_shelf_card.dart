import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/models/song.dart';
import '../../../shared/theme/app_theme.dart';
import '../../library/album_cover_art.dart';
import '../../library/user_library_store.dart';
import '../../shell/shell_world_tokens.dart';

/// D03 mockup-faithful album on a shelf: scenic cover + left spine badge.
class VinylShelfCard extends ConsumerWidget {
  const VinylShelfCard({
    super.key,
    required this.song,
    this.width = 168,
    this.height = 210,
  });

  final SongSummary song;
  final double width;
  final double height;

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = ref.watch(userLibraryProvider).favorites.contains(song.id);
    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/practice/${song.id}'),
          borderRadius: BorderRadius.circular(10),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x99000000),
                  blurRadius: 18,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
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
                        Positioned.fill(child: AlbumCoverArt(song: song)),
                        Positioned(
                          left: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _diffBadge.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              song.difficultyLabel,
                              style: AppTheme.body(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton(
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
                              size: 20,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.2,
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
                                '${song.artist} · ${song.bpm} BPM',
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
      ),
    );
  }
}

/// Dark wood shelf strip behind a horizontal album row (D03 mockup).
class VinylShelfBand extends StatelessWidget {
  const VinylShelfBand({
    super.key,
    required this.title,
    required this.songs,
    required this.horizontal,
  });

  final String title;
  final List<SongSummary> songs;
  final double horizontal;

  @override
  Widget build(BuildContext context) {
    // Shelf band keeps vinyl structure; paints with classic cream surfaces.
    return Container(
      margin: EdgeInsets.fromLTRB(horizontal * 0.35, 10, horizontal * 0.35, 0),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppColors.surface,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title,
              style: AppTheme.body(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: songs.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, i) => VinylShelfCard(song: songs[i]),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: LinearGradient(
                colors: [
                  Color.lerp(AppColors.accent, Colors.white, 0.35)!,
                  AppColors.accent,
                  Color.lerp(AppColors.accent, Colors.black, 0.15)!,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
