import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../streaks/models/user_streak.dart';
import '../models/next_lesson.dart';

/// Hai ô số liệu dưới thẻ việc tối nay: mục tiêu XP hôm nay và tiến độ lộ trình.
///
/// Chưa tải được thì hiện gạch ngang chứ không hiện 0 — 0 là một kết luận.
class HomeStatTiles extends StatelessWidget {
  const HomeStatTiles({super.key, required this.goal, required this.path});

  final DailyGoalProgress? goal;
  final NextLesson? path;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _GoalTile(goal: goal)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: _PathTile(path: path)),
          ],
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.unit,
    required this.meter,
    required this.semantics,
    this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final Widget meter;
  final String semantics;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: onTap != null,
      label: semantics,
      excludeSemantics: true,
      onTap: onTap,
      child: CozyPanel(
        radius: 18,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: AppTypography.ui(
                    size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
            const SizedBox(height: AppSpacing.sm),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: value),
                TextSpan(
                  text: ' $unit',
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textSecondary),
                ),
              ]),
              style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            meter,
          ],
        ),
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.goal});

  final DailyGoalProgress? goal;

  @override
  Widget build(BuildContext context) {
    final goal = this.goal;
    return _Tile(
      label: 'Mục tiêu hôm nay',
      value: goal == null ? '—' : '${goal.todayXp}',
      unit: goal == null ? 'XP' : '/ ${goal.targetXp} XP',
      semantics: goal == null
          ? 'Mục tiêu hôm nay: đang tải'
          : 'Mục tiêu hôm nay: ${goal.todayXp} trên ${goal.targetXp} XP',
      meter: SoftProgressBar(value: goal?.ratio ?? 0),
      onTap: () => context.push('/streak'),
    );
  }
}

class _PathTile extends StatelessWidget {
  const _PathTile({required this.path});

  final NextLesson? path;

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    final total = path?.totalInLevel ?? 0;
    final done = path?.completedInLevel ?? 0;
    final current = path?.lesson == null ? null : done;
    return _Tile(
      label: 'Lộ trình ${path?.level ?? ''}'.trim(),
      value: path == null ? '—' : '$done',
      unit: '/ ${path == null ? '—' : total} bài',
      semantics: path == null ? 'Lộ trình: đang tải' : 'Lộ trình ${path.level}: $done trên $total bài, mở lộ trình',
      // Nhiều bài quá thì từng đoạn mỏng như sợi chỉ: chuyển sang thanh liền.
      meter: total == 0
          ? const SoftProgressBar(value: 0)
          : total <= 24
              ? SegmentBar(total: total, done: done, current: current, height: 8)
              : SoftProgressBar(value: done / total, fill: AppColors.progress),
      onTap: () => context.push(path == null ? '/roadmap' : '/roadmap?level=${path.level}'),
    );
  }
}

/// Bốn lối tắt dưới cùng: Từ vựng, Kanji, Bảng chữ, Đọc báo.
class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({super.key, this.onKanaClosed});

  final VoidCallback? onKanaClosed;

  Future<void> _open(BuildContext context, String route) async {
    await context.push(route);
    if (context.mounted && route == '/kana') onKanaClosed?.call();
  }

  static final _items = <(String, LineIconData, String)>[
    ('Từ vựng', CozyIcon.bookmark, '/vocabulary'),
    ('Kanji', CozyIcon.brush, '/kanji'),
    ('Bảng chữ', CozyIcon.grid, '/kana'),
    ('Đọc báo', CozyIcon.news, '/news'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      label: 'Lối tắt',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, icon, route) in _items)
            Expanded(
              child: Semantics(
                button: true,
                label: label,
                excludeSemantics: true,
                onTap: () => _open(context, route),
                child: InkWell(
                  onTap: () => _open(context, route),
                  borderRadius: AppRadius.lgAll,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surfaceVariant,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.border),
                          ),
                          child: LineIcon(icon, size: 22, color: colors.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        Text(label,
                            textAlign: TextAlign.center,
                            style: AppTypography.ui(
                                size: AppTypography.caption, weight: FontWeight.w700, color: colors.textPrimary)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
