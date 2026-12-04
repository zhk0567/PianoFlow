import 'dart:ui';

import 'package:flutter/material.dart';

import '../../shared/theme/app_theme.dart';
import 'shell_world_tokens.dart';

/// 悬浮液态玻璃导航岛；可选 [header] 把迷你播放并入同一圆角容器。
class ShellGlassDock extends StatelessWidget {
  const ShellGlassDock({
    super.key,
    required this.selectedIndex,
    required this.items,
    required this.onSelect,
    this.dark = true,
    this.compactLabels = false,
    this.header,
  });

  final int selectedIndex;
  final List<ShellDockItem> items;
  final ValueChanged<int> onSelect;
  final bool dark;
  final bool compactLabels;

  /// 岛内上半区（如迷你 now-playing）；为空 / shrink 时只显示 Tab。
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final accent = dark ? D01StageTokens.hitAmber : AppColors.accent;
    final hasHeader = header != null;
    final radius = hasHeader ? 26.0 : 24.0;

    // Stack 悬浮时仍保留 heightFactor，避免被无限高约束撑满。
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: hasHeader ? 620 : 520),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: dark
                          ? [
                              Colors.white.withValues(alpha: 0.10),
                              Colors.white.withValues(alpha: 0.04),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.42),
                              AppColors.surface.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0.18),
                            ],
                    ),
                    border: Border.all(
                      width: 1,
                      color: dark
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.65),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: dark
                            ? const Color(0x66000000)
                            : AppColors.textPrimary.withValues(alpha: 0.10),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(alpha: dark ? 0.06 : 0.35),
                        blurRadius: 0,
                        offset: const Offset(0, 0.5),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ?header,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                        child: Row(
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Expanded(
                                child: _DockTile(
                                  item: items[i],
                                  selected: selectedIndex == i,
                                  accent: accent,
                                  dark: dark,
                                  iconOnly: compactLabels,
                                  onTap: () => onSelect(i),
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
        ),
      ),
    );
  }
}

class ShellDockItem {
  const ShellDockItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _DockTile extends StatelessWidget {
  const _DockTile({
    required this.item,
    required this.selected,
    required this.accent,
    required this.dark,
    required this.iconOnly,
    required this.onTap,
  });

  final ShellDockItem item;
  final bool selected;
  final Color accent;
  final bool dark;
  final bool iconOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final idle = dark ? D01StageTokens.textMuted : AppColors.textSecondary;
    final fg = selected ? accent : idle;
    final bg = selected
        ? (dark
            ? accent.withValues(alpha: 0.18)
            : AppColors.accent.withValues(alpha: 0.14))
        : Colors.transparent;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            vertical: iconOnly ? 6 : 4,
            horizontal: 2,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: selected
                ? Border.all(
                    color: accent.withValues(alpha: dark ? 0.28 : 0.35),
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 20,
                color: fg,
              ),
              if (!iconOnly) ...[
                const SizedBox(height: 1),
                Text(
                  item.label,
                  style: AppTheme.body(
                    fontSize: 11,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
