import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../models/grammar_cloze.dart';

/// Một câu điền mẫu: câu có chỗ trống chấm cát trên tờ giấy, các phương án xếp
/// dọc (mẫu có thể dài cả câu). Chọn xong thì chỗ trống hiện đáp án, nghĩa tiếng
/// Việt của câu hiện bên dưới (hiện trước thì lộ đáp án), kèm tên mẫu và nghĩa
/// của nó để biết mình vừa ôn mẫu nào.
class GrammarClozeView extends StatelessWidget {
  const GrammarClozeView({
    super.key,
    required this.question,
    required this.picked,
    required this.onPick,
    required this.onOpenGrammar,
  });

  final GrammarCloze question;
  final int? picked;
  final ValueChanged<int> onPick;
  final VoidCallback onOpenGrammar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answered = picked != null;
    final correct = picked == question.answer;
    final sentenceStyle = AppTypography.japaneseBody(color: colors.textPrimary).copyWith(fontSize: 22, height: 1.7);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizPrompt(
          hint: 'Chọn phần điền vào chỗ trống',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: sentenceStyle,
                  children: [
                    TextSpan(text: question.before),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child:
                          _Blank(text: answered ? question.answerText : null, correct: correct, style: sentenceStyle),
                    ),
                    TextSpan(text: question.after),
                  ],
                ),
                semanticsLabel: answered ? question.sentence : '${question.before}, chỗ trống, ${question.after}',
              ),
              if (answered && question.translation != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(question.translation!,
                    style: AppTypography.ui(size: 15, color: colors.textSecondary, height: 1.45)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        QuizChoices(
          choices: question.choices,
          japanese: true,
          stateOf: (index) => QuizChoiceState.of(index: index, picked: picked, answer: question.answer),
          onPick: answered ? null : onPick,
        ),
        if (answered) ...[
          const SizedBox(height: AppSpacing.lg),
          QuizFeedback(
            correct: correct,
            title: correct ? 'Đúng rồi.' : 'Chưa đúng: cần điền「${question.answerText}」.',
            child: _GrammarNote(
              title: question.grammar.title,
              meaning: question.grammar.meaning,
              onOpen: onOpenGrammar,
            ),
          ),
        ],
      ],
    );
  }
}

/// Mẫu vừa ôn: tên mẫu, nghĩa, lối mở trang chi tiết.
class _GrammarNote extends StatelessWidget {
  const _GrammarNote({required this.title, required this.meaning, required this.onOpen});

  final String title;
  final String meaning;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.ui(size: 16, weight: FontWeight.w800, color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text(meaning, style: AppTypography.ui(size: 14, color: colors.textSecondary, height: 1.45)),
          CozyTextLink(label: 'Xem mẫu này', onPressed: onOpen),
        ],
      ),
    );
  }
}

/// Chỗ trống trong câu: chưa trả lời là gạch chấm cát; đã trả lời thì hiện
/// đáp án đúng, gạch liền màu đúng/sai.
class _Blank extends StatelessWidget {
  const _Blank({required this.text, required this.correct, required this.style});

  final String? text;
  final bool correct;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = text == null ? colors.sand : colors.readable(correct ? colors.ok : colors.bad);
    return Container(
      constraints: const BoxConstraints(minWidth: 64),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: text == null ? colors.sand.withValues(alpha: 0.14) : null,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        border: Border(bottom: BorderSide(color: line, width: 2.5)),
      ),
      child:
          Text(text ?? ' ', style: style.copyWith(height: 1.3, fontWeight: FontWeight.w700, color: colors.textPrimary)),
    );
  }
}
