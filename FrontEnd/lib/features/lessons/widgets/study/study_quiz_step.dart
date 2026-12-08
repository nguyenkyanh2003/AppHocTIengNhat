import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/cozy_marks.dart';
import '../../../../shared/widgets/cozy_quiz.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../models/quick_quiz.dart';

/// Kiểm tra nhanh cuối bài (và chặng ôn): nhìn từ, chọn nghĩa. Mỗi câu một tờ
/// giấy; chọn xong là biết đúng sai ngay ngay trên phương án — phản hồi tức
/// thì là thứ giữ nhịp học.
class StudyQuizStep extends StatelessWidget {
  const StudyQuizStep({
    super.key,
    required this.questions,
    required this.answerOf,
    required this.onAnswer,
  });

  final List<QuizQuestion> questions;
  final int? Function(int question) answerOf;
  final void Function(int question, int choice) onAnswer;

  @override
  Widget build(BuildContext context) {
    final answered = [for (var q = 0; q < questions.length; q++) answerOf(q)].whereType<int>().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Chọn nghĩa đúng của mỗi từ. Đã trả lời $answered/${questions.length} câu.',
            style: AppTypography.ui(size: 15, color: context.colors.textSecondary, height: 1.45)),
        const SizedBox(height: AppSpacing.lg),
        for (var q = 0; q < questions.length; q++) ...[
          _QuestionCard(
            number: q + 1,
            question: questions[q],
            chosen: answerOf(q),
            onChoose: (choice) => onAnswer(q, choice),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.question,
    required this.chosen,
    required this.onChoose,
  });

  final int number;
  final QuizQuestion question;
  final int? chosen;
  final ValueChanged<int> onChoose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answered = chosen != null;
    final correct = answered && question.isCorrect(chosen!);
    final tone = colors.readable(correct ? colors.ok : colors.bad);

    return CozyPanel(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel('Câu $number'),
          const SizedBox(height: AppSpacing.xs),
          Text(question.word.word,
              style: AppTypography.japaneseDisplay(size: 34, color: colors.textPrimary).copyWith(height: 1.25)),
          if (question.word.hiragana.isNotEmpty)
            Text(question.word.hiragana, style: AppTypography.japaneseReading(color: colors.textSecondary)),
          const SizedBox(height: 14),
          QuizChoices(
            choices: question.choices,
            stateOf: (index) => QuizChoiceState.of(index: index, picked: chosen, answer: question.correctIndex),
            onPick: answered ? null : onChoose,
          ),
          if (answered) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  LineIcon(correct ? CozyIcon.check : CozyIcon.close, size: 16, strokeWidth: 2.8, color: tone),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      correct ? 'Chính xác!' : 'Chưa đúng — nghĩa đúng được tô xanh.',
                      style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: tone),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
