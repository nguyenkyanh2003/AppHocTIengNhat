import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../models/exercise.dart';

/// Một lần làm bài trong lịch sử: điểm trong ô vuông bên trái, bài và số câu
/// đúng ở giữa, nhãn đạt / chưa đạt bên phải.
class ExerciseHistoryCard extends StatelessWidget {
  const ExerciseHistoryCard({
    super.key,
    required this.result,
  });

  final ExerciseResult result;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPassed = result.passed;

    // Bài tập đã bị xoá thì lịch sử vẫn giữ kết quả, chỉ thiếu tên bài.
    final exerciseTitle = result.exercise?.title ?? 'Bài tập đã hoàn thành';
    final exerciseLevel = result.exercise?.level ?? '';
    final exerciseType = result.exercise?.type ?? '';
    final formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(result.createdAt);
    final tone = isPassed ? colors.primary : colors.error;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        radius: 18,
        // Mở màn kết quả của đúng lần làm này.
        onTap: () => context.push('/exercise/result/${result.id}'),
        child: Row(
          children: [
            Semantics(
              label: '${result.score.toInt()} điểm',
              excludeSemantics: true,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: colors.isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${result.score.toInt()}',
                    style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.readable(tone)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exerciseTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (exerciseLevel.isNotEmpty) LevelBadge(exerciseLevel, compact: true),
                      if (exerciseType.isNotEmpty)
                        Text(
                          exerciseType,
                          style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Đúng ${result.correctAnswers}/${result.totalQuestions} · ${_formatTime(result.timeSpent)} · $formattedDate',
                    style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: colors.isDark ? 0.2 : 0.12),
                borderRadius: AppRadius.pillAll,
              ),
              child: Text(
                isPassed ? 'Đạt' : 'Chưa đạt',
                style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: colors.readable(tone)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}
