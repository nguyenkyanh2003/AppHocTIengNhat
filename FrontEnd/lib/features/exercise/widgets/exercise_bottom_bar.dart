import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/exercise.dart';

/// Đồng hồ và các nút chuyển câu, nộp bài.
///
/// Chế độ Luyện không tính giờ nên [clock] là `null` và đồng hồ ẩn đi.
///
/// Nằm thẳng trên nền giấy, không có thanh riêng: nút lùi vuông có viền, nút
/// chính màu sage — cùng chân màn với phiên học bài.
class ExerciseBottomBar extends StatelessWidget {
  const ExerciseBottomBar({
    super.key,
    required this.exercise,
    required this.clock,
    required this.sealed,
    required this.pageController,
    required this.currentQuestionIndex,
    required this.isSubmitting,
    required this.submitExercise,
  });

  final Exercise exercise;
  final ValueNotifier<int>? clock;
  final bool sealed;
  final PageController pageController;
  final int currentQuestionIndex;
  final bool isSubmitting;
  final Future<void> Function() submitExercise;

  @override
  Widget build(BuildContext context) {
    final isFirstQuestion = currentQuestionIndex == 0;
    final showSubmit = sealed || currentQuestionIndex == exercise.questions.length - 1;

    return ContentPane(
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (clock case final timer?) ...[
            ValueListenableBuilder<int>(
              valueListenable: timer,
              builder: (_, elapsed, __) => _Clock(elapsed: elapsed),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            children: [
              if (!isFirstQuestion) ...[
                CozySquareButton(
                  icon: CozyIcon.arrowLeft,
                  tooltip: 'Câu trước',
                  onPressed: () => pageController.previousPage(
                    duration: AppDurations.normal,
                    curve: Curves.easeInOut,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: CozyPrimaryButton(
                  label: sealed && !isSubmitting ? 'Nộp lại' : (showSubmit ? 'Nộp bài' : 'Câu tiếp'),
                  height: 56,
                  busy: isSubmitting,
                  leadingIcon: showSubmit ? CozyIcon.check : null,
                  trailingIcon: showSubmit ? null : CozyIcon.arrowRight,
                  onPressed: () {
                    if (showSubmit) {
                      submitExercise();
                    } else {
                      pageController.nextPage(duration: AppDurations.normal, curve: Curves.easeInOut);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Thời gian đã làm bài.
class _Clock extends StatelessWidget {
  const _Clock({required this.elapsed});

  final int elapsed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final minutes = (elapsed ~/ 60).toString().padLeft(2, '0');
    final seconds = (elapsed % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, color: colors.textSecondary, size: 18),
          const SizedBox(width: 6),
          Text(
            '$minutes:$seconds',
            style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}
