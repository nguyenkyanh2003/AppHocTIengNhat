import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../providers/progress_provider.dart';
import 'progress_panel.dart';

/// Lưới số liệu tổng quan ở đầu màn Tiến độ: số to, nhãn nhỏ, một biểu tượng
/// cùng một sắc sage — sáu ô cùng tầm quan trọng thì không ô nào được rực hơn.
class ProgressStatsOverview extends StatelessWidget {
  const ProgressStatsOverview({super.key, required this.provider});

  final ProgressProvider provider;

  @override
  Widget build(BuildContext context) {
    final stats = provider.stats;
    if (stats == null) return const SizedBox.shrink();

    final tiles = [
      (Icons.spellcheck, 'Từ vựng', '${stats.vocabularyLearned}'),
      (Icons.draw_outlined, 'Kanji', '${stats.kanjiReviewing}'),
      (Icons.quiz_outlined, 'Bài tập', '${stats.exercisesCompleted}'),
      (Icons.menu_book_outlined, 'Bài học', '${stats.lessonsCompleted}'),
      (Icons.schedule, 'Thời gian', stats.formattedStudyTime),
      (Icons.local_florist_outlined, 'Chuỗi ngày', '${stats.currentStreak} ngày'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgressSectionTitle('Thống kê tổng quan'),
        LayoutBuilder(
          builder: (context, constraints) => GridView.count(
            // Số cột tính từ chỗ trống thật của vùng nội dung; bề rộng cửa sổ
            // không trừ rail nên dùng nó sẽ ra thừa một cột trên desktop.
            crossAxisCount: (constraints.maxWidth ~/ 220).clamp(2, 4),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 1.6,
            children: [
              for (final (icon, label, value) in tiles) _StatCard(icon: icon, label: label, value: value),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: ProgressPanel(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: calm.sage),
            AppGap.xs,
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w800, color: calm.textPrimary)),
              ),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
