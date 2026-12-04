import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/theme/app_theme.dart';
import '../../shared/theme/visual_world.dart';
import '../../shared/theme/visual_world_controller.dart';

/// Gallery to preview and apply all ten visual worlds.
class VisualWorldsPage extends ConsumerWidget {
  const VisualWorldsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(visualWorldProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('视觉方向 · 10 案预览'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          Text(
            '点选即全局应用（壳层 + 练习舞台）。可到首页 / 曲库 / 练习页对照观感。',
            style: AppTheme.body(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '当前：${selected.number}. ${selected.titleZh}',
            style: AppTheme.body(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 16),
          for (final id in VisualWorldId.values) ...[
            _WorldCard(
              id: id,
              selected: id == selected,
              onApply: () async {
                await ref.read(visualWorldProvider.notifier).select(id);
              },
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.go('/discover'),
            child: const Text('回首页看效果'),
          ),
        ],
      ),
    );
  }
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({
    required this.id,
    required this.selected,
    required this.onApply,
  });

  final VisualWorldId id;
  final bool selected;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final tokens = visualTokensFor(id);
    final swatches = tokens.swatches;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(
          color: selected ? AppColors.accent : AppColors.borderSubtle,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onApply,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 72,
              child: Row(
                children: [
                  for (final c in swatches)
                    Expanded(child: ColoredBox(color: c)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${id.number}. ${id.titleZh}',
                          style: AppTheme.body(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          id.blurbZh,
                          style: AppTheme.body(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: onApply,
                    style: selected
                        ? null
                        : FilledButton.styleFrom(
                            backgroundColor: AppColors.surfaceAlt,
                            foregroundColor: AppColors.textPrimary,
                          ),
                    child: Text(selected ? '使用中' : '应用'),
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
