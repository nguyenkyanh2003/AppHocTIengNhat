import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/exercise.dart';

/// Một câu hỏi cùng các lựa chọn trả lời.
///
/// Câu hỏi là **chữ trên nền trang**, không phải một thẻ: nó là nội dung của
/// màn, còn thẻ có viền thì dành cho thứ bấm được. Trước đây câu hỏi nằm trong
/// một hộp có bóng đổ kèm nhãn chữ "Câu hỏi" và một badge số thứ tự — thanh
/// tiến độ đã nói "Câu 3/10" rồi, nên cả ba thứ đó chỉ là lớp vỏ.
class ExerciseQuestionCard extends StatelessWidget {
  const ExerciseQuestionCard({
    super.key,
    required this.question,
    required this.index,
    required this.userAnswers,
    required this.selectAnswer,
  });

  final Question question;
  final int index;
  final Map<String, String> userAnswers;
  final void Function(String questionId, String answerId) selectAnswer;

  @override
  Widget build(BuildContext context) {
    final selected = userAnswers[question.id];

    return SingleChildScrollView(
      child: ContentPane(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              question.content,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            AppGap.xl,
            for (final (position, answer) in question.answers.indexed) ...[
              if (position > 0) AppGap.md,
              _Option(
                answer: answer,
                letter: String.fromCharCode(65 + position),
                selected: selected == answer.id,
                position: position + 1,
                total: question.answers.length,
                onSelect: () => selectAnswer(question.id, answer.id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Một phương án trả lời.
///
/// `InkWell` chứ không `GestureDetector`: phương án là thứ người học chạm
/// nhiều nhất trong cả app, nên nó phải có vệt chạm, trạng thái trỏ chuột, nhận
/// được tiêu điểm bàn phím, và được đọc ra là một lựa chọn trong nhóm.
class _Option extends StatelessWidget {
  const _Option({
    required this.answer,
    required this.letter,
    required this.selected,
    required this.position,
    required this.total,
    required this.onSelect,
  });

  final Answer answer;
  final String letter;
  final bool selected;
  final int position;
  final int total;
  final VoidCallback onSelect;

  static const double _marker = 28;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: 'Phương án $position trên $total: ${answer.content}',
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.primarySoft : colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(
            color: selected ? colors.primary : colors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: _marker,
                  height: _marker,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? colors.primary : colors.surface,
                    border: Border.all(
                      color: selected ? colors.primary : colors.textDisabled,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    letter,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: selected
                              ? Theme.of(context).colorScheme.onPrimary
                              : colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                AppGap.md,
                Expanded(
                  child: Text(
                    answer.content,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: selected ? colors.primaryStrong : colors.textPrimary,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                  ),
                ),
                if (selected) ...[
                  AppGap.sm,
                  Icon(Icons.check_circle, color: colors.primary, size: 24),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
