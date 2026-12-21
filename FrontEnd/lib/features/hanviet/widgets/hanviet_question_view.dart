import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/hanviet.dart';

/// Một câu đoán nghĩa: chữ to trên tờ giấy, âm Hán Việt gạch chân cát làm gợi ý,
/// bốn nghĩa để chọn. Chọn xong thì đánh dấu ngay trên phương án và hiện lời
/// giải; câu bẫy dùng dấu "!" màu đất để khác với một câu sai thường.
class HanvietQuestionView extends StatelessWidget {
  const HanvietQuestionView({
    super.key,
    required this.question,
    required this.picked,
    required this.onPick,
  });

  final HanvietQuestion question;
  final int? picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answered = picked != null;
    final correct = picked == question.answer;
    final trap = question.isTrap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizPrompt(
          hint: 'Nghĩa là gì?',
          center: true,
          child: Column(
            children: [
              Text(question.word,
                  textAlign: TextAlign.center,
                  style: AppTypography.japaneseDisplay(size: 52, color: colors.textPrimary).copyWith(height: 1.2)),
              // Cách đọc và nút nghe chỉ hiện sau khi chọn: nghe trước là lộ
              // cách đọc, và câu hỏi thành đoán theo âm Nhật thay vì Hán Việt.
              if (answered && question.reading.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(question.reading, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                    ),
                    CozyIconButton(
                      icon: CozyIcon.speaker,
                      tooltip: 'Nghe phát âm',
                      color: colors.primary,
                      onPressed: () =>
                          pronounce(context, text: question.reading, hint: 'Câu hỏi vẫn làm được bằng mắt.'),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              HanVietTag(question.hanviet, size: 16),
            ],
          ),
        ),
        const SizedBox(height: 18),
        QuizChoices(
          choices: question.choices,
          stateOf: (index) => QuizChoiceState.of(index: index, picked: picked, answer: question.answer),
          onPick: answered ? null : onPick,
        ),
        if (answered) ...[
          const SizedBox(height: AppSpacing.lg),
          QuizFeedback(
            correct: correct,
            warning: trap,
            title: switch ((correct, trap)) {
              (true, true) => 'Đúng — bạn đã tránh được bẫy!',
              (true, false) => 'Đúng rồi',
              (false, true) => 'Đây là một bẫy Hán Việt',
              (false, false) => 'Chưa đúng',
            },
            detail: question.explanation,
          ),
        ],
      ],
    );
  }
}
