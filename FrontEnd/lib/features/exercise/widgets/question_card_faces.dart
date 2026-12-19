import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/exercise.dart';

/// Mặt trước thẻ câu sai: đề và các phương án, không đánh dấu phương án nào.
///
/// Phương án là chữ thường chứ không phải ô bấm: ở lịch ôn người học tự nhớ đáp
/// án rồi mới lật thẻ, như mọi loại thẻ khác.
class QuestionCardFront extends StatelessWidget {
  const QuestionCardFront({super.key, required this.question, this.exerciseTitle = ''});

  final Question question;

  /// Bài tập mà câu này được lấy ra; rỗng thì không hiện.
  final String exerciseTitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (exerciseTitle.isNotEmpty) _Source(exerciseTitle),
        const SizedBox(height: AppSpacing.md),
        Text(question.content,
            style: AppTypography.ui(size: 22, weight: FontWeight.w700, color: colors.textPrimary, height: 1.45)),
        const SizedBox(height: AppSpacing.lg),
        for (final (index, answer) in question.answers.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('${index + 1}.',
                    style: AppTypography.ui(
                        size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textSecondary)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(answer.content,
                      style: AppTypography.ui(
                          size: AppTypography.body, weight: FontWeight.w600, color: colors.textPrimary, height: 1.35)),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Nhớ đáp án rồi chạm để lật thẻ',
          textAlign: TextAlign.center,
          style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// Mặt sau thẻ câu sai: đề, đáp án đúng, và lời giải nếu đề có.
class QuestionCardBack extends StatelessWidget {
  const QuestionCardBack({super.key, required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answer = question.correctAnswer;
    final explanation = question.explanation?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.md),
        Text(question.content,
            style: AppTypography.ui(
                size: AppTypography.body, weight: FontWeight.w600, color: colors.textSecondary, height: 1.45)),
        if (answer != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Đáp án đúng',
              style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.readable(colors.ok))),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: LineIcon(CozyIcon.check, size: 22, strokeWidth: 2.6, color: colors.readable(colors.ok)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(answer.content,
                    style:
                        AppTypography.ui(size: 22, weight: FontWeight.w700, color: colors.textPrimary, height: 1.35)),
              ),
            ],
          ),
        ],
        if (explanation.isNotEmpty) ...[
          const SizedBox(height: 18),
          DashedRule(color: colors.border),
          const SizedBox(height: 14),
          Text(explanation,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.5)),
        ],
      ],
    );
  }
}

class _Source extends StatelessWidget {
  const _Source(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: context.colors.textSecondary),
      );
}
