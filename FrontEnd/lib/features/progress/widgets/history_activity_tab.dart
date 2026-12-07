import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/async_view.dart';
import '../../streaks/models/user_streak.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/xp_activity.dart';
import 'progress_panel.dart';

/// Tab Hoạt động: các lần nhận XP, lọc theo nhóm hoạt động.
class HistoryActivityTab extends StatefulWidget {
  const HistoryActivityTab({super.key, required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  State<HistoryActivityTab> createState() => _HistoryActivityTabState();
}

class _HistoryActivityTabState extends State<HistoryActivityTab> {
  /// `null` là "Tất cả".
  XpActivityKind? _filter;

  static const _filters = [
    XpActivityKind.lesson,
    XpActivityKind.exercise,
    XpActivityKind.review,
    XpActivityKind.reward,
  ];

  Widget _chip(String label, XpActivityKind? value) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == value,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              _chip('Tất cả', null),
              for (final kind in _filters) _chip(kind.label, kind),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<List<XPHistory>>(
            state: context.watch<StreakProvider>().xpHistoryState,
            onRetry: widget.onRefresh,
            isEmpty: (items) => items.isEmpty,
            emptyTitle: 'Chưa có hoạt động nào',
            emptyMessage: 'Bắt đầu học để ghi lại hoạt động!',
            emptyIcon: Icons.history,
            builder: (context, items) {
              final filter = _filter;
              final shown = filter == null
                  ? items
                  : items
                      .where((item) => xpActivityKindOf(item.reason) == filter)
                      .toList();
              if (shown.isEmpty) {
                return EmptyStateView(
                  title:
                      'Không có hoạt động nhóm ${filter?.label.toLowerCase()}',
                  icon: Icons.filter_alt_off_outlined,
                );
              }
              return RefreshIndicator(
                onRefresh: widget.onRefresh,
                child: ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  itemCount: shown.length,
                  itemBuilder: (context, index) =>
                      _ActivityTile(item: shown[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item});

  final XPHistory item;

  static final _format = DateFormat("dd/MM/yyyy 'lúc' HH:mm");

  (IconData, Color) get _style => switch (xpActivityKindOf(item.reason)) {
        XpActivityKind.lesson => (Icons.menu_book, AppColors.lesson),
        XpActivityKind.exercise => (Icons.quiz, AppColors.exercise),
        XpActivityKind.review => (Icons.replay, AppColors.progress),
        XpActivityKind.reward => (Icons.emoji_events, AppColors.warning),
        XpActivityKind.other => (Icons.star, AppColors.neutral),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style;
    final calm = CalmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ProgressPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: AppRadius.mdAll,
              ),
              child:
                  Icon(icon, color: context.colors.readable(color), size: 24),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.reason,
                    style: AppTypography.ui(
                      size: AppTypography.bodySmall,
                      weight: FontWeight.w700,
                      color: calm.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _format.format(item.earnedAt.toLocal()),
                    style: AppTypography.ui(
                      size: AppTypography.caption,
                      color: calm.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '+${item.amount} XP',
              style: AppTypography.ui(
                size: AppTypography.caption,
                weight: FontWeight.w800,
                color: calm.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
