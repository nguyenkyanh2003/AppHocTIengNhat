import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/exercise.dart';

/// Một bài tập trong danh sách.
class ExerciseListCard extends StatelessWidget {
  const ExerciseListCard({
    super.key,
    required this.exercise,
  });

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final description = exercise.description;
    final meta = [
      '${exercise.questionCount} câu',
      if (exercise.timeLimit > 0) '${exercise.timeLimit} phút',
      '${exercise.totalAttempts} lượt làm',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        radius: 18,
        onTap: () => context.push('/exercise/${exercise.id}'),
        child: Row(
          children: [
            Hero(
              tag: 'exercise_${exercise.id}',
              child: IconSquare(_typeIcon(exercise.type), color: _typeColor(exercise.type), size: 48),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.title,
                    style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                  ),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  // Nhãn cấp đứng cùng dòng số câu: đặt trước tên thì tên dài rớt
                  // xuống dòng dưới và nhãn đứng trơ một mình.
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      LevelBadge(exercise.level, compact: true),
                      Text(
                        meta,
                        style: AppTypography.ui(
                            size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
          ],
        ),
      ),
    );
  }

  static Color _typeColor(String type) => switch (type) {
        'Từ vựng' => AppColors.vocabulary,
        'Ngữ pháp' => AppColors.grammar,
        'Kanji' => AppColors.kanji,
        'Tổng hợp' => AppColors.exercise,
        _ => AppColors.neutral,
      };

  static IconData _typeIcon(String type) => switch (type) {
        'Từ vựng' => Icons.spellcheck,
        'Ngữ pháp' => Icons.book_outlined,
        'Kanji' => Icons.draw_outlined,
        'Tổng hợp' => Icons.dashboard_outlined,
        _ => Icons.quiz_outlined,
      };
}
