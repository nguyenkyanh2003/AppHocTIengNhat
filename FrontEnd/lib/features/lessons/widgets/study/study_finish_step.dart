import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/state/view_state.dart';
import '../../../../shared/widgets/count_up_text.dart';
import '../../../../shared/widgets/yuzu_mascot.dart';
import '../../models/lesson_progress.dart';
import '../lesson_action_button.dart';
import 'study_recap_card.dart';

/// Kết quả phiên học — XP thật vừa nhận, số từ và chữ Hán đã nhớ, điểm kiểm
/// tra, thẻ "Bài này có gì" — và hai lối đi tiếp: làm bài tập của bài, hoặc quay về trang bài học.
///
/// Chỉ ăn mừng sau khi server đã lưu xong; lưu lỗi thì nói rõ và cho thử lại,
/// không hiện "Chúc mừng" cho một bài chưa được ghi nhận.
///
/// Đây là đỉnh của phiên học, và quy tắc đỉnh–cuối nói đây là thứ người học
/// nhớ lại. Nên Yuzu có mặt, và số XP chạy từ 0 lên — một chuyển động duy nhất,
/// không phải một màn ăn mừng ồn ào.
class StudyFinishStep extends StatelessWidget {
  const StudyFinishStep({
    super.key,
    required this.completion,
    required this.xpEarned,
    required this.learnedWords,
    required this.totalWords,
    required this.learnedKanji,
    required this.totalKanji,
    required this.quizCorrect,
    required this.quizTotal,
    required this.onRetry,
    required this.onExercises,
    required this.onDone,
    this.recap = const StudyRecapCard(),
  });

  final ViewState<LessonProgress> completion;

  /// XP nhận được trong phiên, `null` khi chưa đọc được số dư mới.
  final int? xpEarned;
  final int learnedWords;
  final int totalWords;
  final int learnedKanji;
  final int totalKanji;
  final int quizCorrect;
  final int quizTotal;
  final VoidCallback onRetry;
  final VoidCallback onExercises;
  final VoidCallback onDone;

  /// "Bài này có gì" — rỗng thì không dựng gì.
  final StudyRecapCard recap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return switch (completion) {
      ViewFailure(:final message) => Column(
          children: [
            Icon(Icons.cloud_off, size: 56, color: context.colors.error),
            AppGap.lg,
            Text(message, style: textTheme.bodyLarge, textAlign: TextAlign.center),
            AppGap.xl,
            LessonActionButton(label: 'Lưu lại kết quả', icon: Icons.refresh, onPressed: onRetry),
          ],
        ),
      ViewData() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: YuzuMascot(
                  size: 132, semanticLabel: 'Mèo Yuzu chúc mừng bạn'),
            ),
            AppGap.md,
            Text(
              'Hoàn thành bài học!',
              textAlign: TextAlign.center,
              style: AppTypography.heroDisplay(size: AppTypography.display, color: context.colors.textPrimary),
            ),
            AppGap.xl,
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                if (xpEarned != null)
                  _Stat(value: '+$xpEarned', count: xpEarned, label: 'XP', color: AppColors.xp),
                if (totalWords > 0) _Stat(value: '$learnedWords/$totalWords', label: 'từ đã nhớ', color: AppColors.success),
                if (totalKanji > 0)
                  _Stat(value: '$learnedKanji/$totalKanji', label: 'chữ Hán đã nhớ', color: AppColors.kanji),
                if (quizTotal > 0) _Stat(value: '$quizCorrect/$quizTotal', label: 'câu đúng', color: AppColors.primary),
              ],
            ),
            if (!recap.isEmpty) ...[
              AppGap.xl,
              recap,
            ],
            const SizedBox(height: AppSpacing.xxl),
            LessonActionButton(label: 'Làm bài tập của bài này', icon: Icons.edit_note, onPressed: onExercises),
            AppGap.md,
            OutlinedButton(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg)),
              onPressed: onDone,
              child: const Text('Về trang bài học'),
            ),
          ],
        ),
      _ => Column(
          children: [
            const CircularProgressIndicator(),
            AppGap.lg,
            Text('Đang lưu kết quả bài học…', style: textTheme.bodyMedium),
          ],
        ),
    };
  }
}

class _Stat extends StatelessWidget {
  const _Stat(
      {required this.value,
      required this.label,
      required this.color,
      this.count});

  final String value;
  final String label;
  final Color color;

  /// Có giá trị thì số chạy từ 0 lên; chỉ khối XP dùng, để đỉnh có đúng một
  /// thứ chuyển động.
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          if (count case final count?)
            CountUpText(
              value: count,
              prefix: '+',
              style: AppTypography.heroDisplay(
                  size: AppTypography.headline,
                  color: context.colors.textPrimary),
            )
          else
            Text(value,
                style: AppTypography.heroDisplay(
                    size: AppTypography.headline,
                    color: context.colors.textPrimary)),
          Text(label, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
