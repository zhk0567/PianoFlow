import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/models/song.dart';
import '../../../shared/theme/app_theme.dart';
import 'vinyl_shelf_card.dart';

/// 旁路保留：练习 Tab 已改回经典奶油卡片墙（`DiscoverTab`），本 widget 不再挂主路径。
class VinylBoutiqueHome extends StatelessWidget {
  const VinylBoutiqueHome({
    super.key,
    required this.wide,
    required this.piece,
    required this.recent,
    required this.favorites,
    required this.catalog,
  });

  final bool wide;
  final SongSummary? piece;
  final List<SongSummary> recent;
  final List<SongSummary> favorites;
  final List<SongSummary> catalog;

  @override
  Widget build(BuildContext context) {
    final horizontal = wide ? 32.0 : 18.0;
    final featured = catalog.take(14).toList();
    return ColoredBox(
      color: AppColors.background,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).top + 12),
          ),
          if (piece != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/practice/${piece!.id}'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                    ),
                    child: Text('正在听：${piece!.title} →'),
                  ),
                ),
              ),
            ),
          if (recent.isNotEmpty)
            SliverToBoxAdapter(
              child: VinylShelfBand(
                title: '最近练习',
                songs: recent,
                horizontal: horizontal,
              ),
            ),
          if (favorites.isNotEmpty)
            SliverToBoxAdapter(
              child: VinylShelfBand(
                title: '我的收藏',
                songs: favorites,
                horizontal: horizontal,
              ),
            ),
          SliverToBoxAdapter(
            child: VinylShelfBand(
              title: '精选上架',
              songs: featured,
              horizontal: horizontal,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}