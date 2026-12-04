import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';
import '../shell/glass_dock.dart';
import 'widgets/continue_mini_player.dart';

/// 唯一壳：底栏单一玻璃岛（上半迷你播放 + 下半 Tab），无侧轨。
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  static List<ShellDockItem> get _items {
    const core = <ShellDockItem>[
      ShellDockItem(
        icon: Icons.piano_outlined,
        selectedIcon: Icons.piano_rounded,
        label: '练习',
      ),
      ShellDockItem(
        icon: Icons.library_music_outlined,
        selectedIcon: Icons.library_music_rounded,
        label: '曲库',
      ),
    ];
    const desktopExtra = <ShellDockItem>[
      ShellDockItem(
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
        label: '考试',
      ),
      ShellDockItem(
        icon: Icons.handyman_outlined,
        selectedIcon: Icons.handyman_rounded,
        label: '工坊',
      ),
    ];
    const profile = ShellDockItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: '我的',
    );
    if (Platform.isAndroid) {
      return [...core, profile];
    }
    return [...core, ...desktopExtra, profile];
  }

  /// 悬浮岛大致高度（播放行 + Tab + 岛内边距）；SafeArea 另计。
  /// 用于给各 Tab 注入底部 padding，避免最后一行被挡住且不「预留整条底栏槽」。
  /// 矮液态玻璃岛净空（播放行压矮后约 96–110）。
  static const double _dockClearance = 108;

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final mq = MediaQuery.of(context);
    final bottomPad = _dockClearance + mq.padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      // 不用 bottomNavigationBar：那会单独占掉一整块底槽。
      // 改为 Stack 悬浮，内容可滚到岛后方。
      body: Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: mq.copyWith(
              padding: mq.padding.copyWith(bottom: bottomPad),
            ),
            child: navigationShell,
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ShellGlassDock(
              selectedIndex: navigationShell.currentIndex,
              items: items,
              onSelect: _goBranch,
              dark: false,
              header: const ContinueMiniPlayer(),
            ),
          ),
        ],
      ),
    );
  }
}
