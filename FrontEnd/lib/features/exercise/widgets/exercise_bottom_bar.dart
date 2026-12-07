import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/exercise.dart';

/// Đồng hồ và các nút chuyển câu, nộp bài.
///
/// Chế độ Luyện không tính giờ nên [timeString] là `null` và đồng hồ ẩn đi.
///
/// Tách khỏi nội dung bằng một đường kẻ mảnh, không phải bóng đổ: thẻ và thanh
/// của app đều phẳng viền mảnh, một mảng bóng xám ở đây đọc ra như lớp khác.
class ExerciseBottomBar extends StatelessWidget {
  const ExerciseBottomBar({
    super.key,
    required this.exercise,
    required this.timeString,
    required this.pageController,
    required this.currentQuestionIndex,
    required this.isSubmitting,
    required this.submitExercise,
  });

  final Exercise exercise;
  final String? timeString;
  final PageController pageController;
  final int currentQuestionIndex;
  final bool isSubmitting;
  final Future<void> Function() submitExercise;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isFirstQuestion = currentQuestionIndex == 0;
    final isLastQuestion = currentQuestionIndex == exercise.questions.length - 1;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      // Viền trên trải hết cửa sổ, nội dung thì thẳng cột với câu hỏi.
      child: ContentPane(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (timeString case final time?) ...[
              _Clock(timeString: time),
              AppGap.md,
            ],
            Row(
              children: [
                if (!isFirstQuestion) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pageController.previousPage(
                        duration: AppDurations.normal,
                        curve: Curves.easeInOut,
                      ),
                      child: const _Label(
                          icon: Icon(Icons.arrow_back), text: 'Câu trước'),
                    ),
                  ),
                  AppGap.md,
                ],
                Expanded(
                  child: FilledButton(
                    style: isLastQuestion
                        ? FilledButton.styleFrom(
                            backgroundColor: AppColors.successStrong,
                            foregroundColor: Colors.white,
                          )
                        : null,
                    onPressed: isSubmitting
                        ? null
                        : () {
                            if (isLastQuestion) {
                              submitExercise();
                            } else {
                              pageController.nextPage(
                                duration: AppDurations.normal,
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                    child: _Label(
                      icon: isSubmitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(isLastQuestion ? Icons.check : Icons.arrow_forward),
                      text: isLastQuestion ? 'Nộp bài' : 'Câu tiếp',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Biểu tượng kèm nhãn trong một nút.
///
/// Nhãn là `Flexible` nên nó **xuống dòng** khi người học phóng cỡ chữ hệ
/// thống, thay vì đẩy nút tràn ra khỏi màn. Cùng cách dựng với
/// `LessonActionButton` của luồng học bài.
class _Label extends StatelessWidget {
  const _Label({required this.icon, required this.text});

  final Widget icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        AppGap.sm,
        Flexible(child: Text(text, textAlign: TextAlign.center)),
      ],
    );
  }
}

/// Thời gian đã làm bài.
class _Clock extends StatelessWidget {
  const _Clock({required this.timeString});

  final String timeString;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, color: colors.primaryStrong, size: 20),
          AppGap.sm,
          Text(
            timeString,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: colors.primaryStrong),
          ),
        ],
      ),
    );
  }
}
