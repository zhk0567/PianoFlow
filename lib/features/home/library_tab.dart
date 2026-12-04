import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/song.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/ui_bits.dart';
import '../library/library_catalog_filter.dart';
import '../library/library_repository.dart';
import '../library/song_card.dart';
import '../library/user_library_store.dart';
import '../practice/verovio_runtime.dart';
import '../practice/verovio_web_host_factory.dart';

/// Library — 「唱片架」：大标题、横滑筛选、宽幅封面网格。
class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key});

  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> {
  String _query = '';
  /// null = 全部难度；1–4 = 入门…高级
  int? _difficulty;
  /// null = 全部风格
  String? _genre;
  /// null = 全部谱种
  ScoreKind? _scoreKind;

  @override
  void initState() {
    super.initState();
    if (verovioPlatformSupported) {
      VerovioRuntime.instance.prewarm();
    }
  }

  List<SongSummary> _filter(
    List<SongSummary> songs, {
    required bool favoritesOnly,
    required Set<String> favoriteIds,
  }) {
    return LibraryCatalogFilter.apply(
      songs,
      query: _query,
      difficulty: _difficulty,
      genre: _genre,
      scoreKind: _scoreKind,
      favoritesOnly: favoritesOnly,
      favoriteIds: favoriteIds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final favoritesOnly = ref.watch(libraryFavoritesOnlyProvider);
    final favoriteIds = ref.watch(userLibraryProvider).favorites;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return catalog.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          '曲库加载失败（详情见控制台 [PianoFlow/Library]）',
          style: AppTheme.body(color: AppColors.textSecondary),
        ),
      ),
      data: (songs) {
        final genres = songs.map((s) => s.genre).toSet().toList()..sort();
        final filtered = _filter(
          songs,
          favoritesOnly: favoritesOnly,
          favoriteIds: favoriteIds,
        );

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? 32 : 20,
                  wide ? 28 : 20,
                  wide ? 32 : 20,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '全部唱片',
                      style: AppTheme.body(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '横向货架看完再来这里筛选 · 正式谱与 OMR 草稿诚实标注',
                      style: AppTheme.body(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      style: AppTheme.body(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                        ),
                        hintText: '搜索曲名、作曲家、风格或谱种',
                        hintStyle: AppTheme.body(
                          color: AppColors.textSecondary,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                      ),
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                    const SizedBox(height: 16),
                    _FilterStrip(
                      songs: songs,
                      scoreKind: _scoreKind,
                      difficulty: _difficulty,
                      genre: _genre,
                      genres: genres,
                      favoritesOnly: favoritesOnly,
                      favoriteCount: favoriteIds.length,
                      onScoreKind: (v) => setState(() => _scoreKind = v),
                      onDifficulty: (v) => setState(() => _difficulty = v),
                      onGenre: (v) => setState(() => _genre = v),
                      onFavoritesOnly: (v) => ref
                          .read(libraryFavoritesOnlyProvider.notifier)
                          .setEnabled(v),
                    ),
                    if (_scoreKind == ScoreKind.omrDraft) ...[
                      const SizedBox(height: 10),
                      Text(
                        SongSummary.omrHonestyNotice,
                        style: AppTheme.body(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      filtered.isEmpty
                          ? (favoritesOnly ? '暂无收藏' : '无匹配曲目')
                          : favoritesOnly
                              ? '${filtered.length} 首收藏'
                              : '${filtered.length} 张唱片',
                      style: AppTheme.body(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  message: favoritesOnly
                      ? '还没有收藏。点封面右上角星标即可收藏，再回到这里查看。'
                      : '没有匹配的曲目，试试换个筛选或关键词',
                  icon: favoritesOnly
                      ? Icons.star_border_rounded
                      : Icons.music_off_outlined,
                ),
              )
            else
              RecordShelfGrid(songs: filtered, wide: wide),
          ],
        );
      },
    );
  }
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.songs,
    required this.scoreKind,
    required this.difficulty,
    required this.genre,
    required this.genres,
    required this.favoritesOnly,
    required this.favoriteCount,
    required this.onScoreKind,
    required this.onDifficulty,
    required this.onGenre,
    required this.onFavoritesOnly,
  });

  final List<SongSummary> songs;
  final ScoreKind? scoreKind;
  final int? difficulty;
  final String? genre;
  final List<String> genres;
  final bool favoritesOnly;
  final int favoriteCount;
  final ValueChanged<ScoreKind?> onScoreKind;
  final ValueChanged<int?> onDifficulty;
  final ValueChanged<String?> onGenre;
  final ValueChanged<bool> onFavoritesOnly;

  @override
  Widget build(BuildContext context) {
    final kindChips = LibraryCatalogFilter.scoreKindChipsFor(songs);
    final diffChips = LibraryCatalogFilter.difficultyChipsFor(songs);
    // Drop selection if that kind/difficulty vanished from the catalog.
    if (scoreKind != null &&
        !kindChips.any((c) => c.$1 == scoreKind)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onScoreKind(null);
      });
    }
    if (difficulty != null &&
        !diffChips.any((c) => c.$1 == difficulty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onDifficulty(null);
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _ShelfChip(
                label: favoriteCount > 0 ? '★ 收藏 ($favoriteCount)' : '★ 收藏',
                selected: favoritesOnly,
                onTap: () => onFavoritesOnly(!favoritesOnly),
              ),
              const SizedBox(width: 8),
              for (final (value, label) in kindChips) ...[
                _ShelfChip(
                  label: label,
                  selected: scoreKind == value,
                  onTap: () => onScoreKind(value),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final (value, label) in diffChips) ...[
                _ShelfChip(
                  label: label,
                  selected: difficulty == value,
                  onTap: () => onDifficulty(value),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        if (genres.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _ShelfChip(
                  label: '全部风格',
                  selected: genre == null,
                  onTap: () => onGenre(null),
                ),
                const SizedBox(width: 8),
                for (final g in genres) ...[
                  _ShelfChip(
                    label: LibraryCatalogFilter.genreLabelZh(g),
                    selected: genre == g,
                    onTap: () => onGenre(g),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ShelfChip extends StatelessWidget {
  const _ShelfChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accent : AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.borderSubtle,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTheme.body(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.onAccent : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class RecordShelfGrid extends StatelessWidget {
  const RecordShelfGrid({
    super.key,
    required this.songs,
    required this.wide,
  });

  final List<SongSummary> songs;
  final bool wide;

  /// 曲库唱片架固定一行 6 张；窄窗缩小卡片，不随宽度改列数。
  static const int fixedCrossAxisCount = 6;

  @override
  Widget build(BuildContext context) {
    const gap = 14.0;
    final hPad = wide ? 32.0 : 20.0;

    final bottom = MediaQuery.paddingOf(context).bottom;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, bottom > 0 ? bottom : 40),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: fixedCrossAxisCount,
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
          // Nearly square album covers — title overlays bottom, no extra text block.
          childAspectRatio: 1.0,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => RecordAlbumCard(song: songs[index]),
          childCount: songs.length,
        ),
      ),
    );
  }
}

/// Kept for any old call sites; forwards to [RecordShelfGrid].
class SoftSongList extends StatelessWidget {
  const SoftSongList({super.key, required this.songs, this.title = '曲目列表'});

  final List<SongSummary> songs;
  final String title;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return RecordShelfGrid(songs: songs, wide: wide);
  }
}
