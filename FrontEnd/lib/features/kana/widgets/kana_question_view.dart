import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kana_mnemonics.dart';
import '../models/kana_quiz.dart';

/// Một câu luyện mặt chữ: chữ to trên tờ giấy, bốn cách đọc xếp lưới hai cột.
/// Chọn xong thì khoanh vòng mực đáp án đúng, gạch phương án sai và mở nút
/// nghe — nghe trước là lộ đáp án. Nhầm thì đưa luôn mẹo nhớ.
class KanaQuestionView extends StatelessWidget {
  const KanaQuestionView({super.key, required this.question, required this.picked, required this.onPick});

  final KanaQuestion question;
  final int? picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answered = picked != null;
    final correct = picked == question.answer;
    final mnemonic = kanaMnemonic(question.character);
    final reading = '${question.character} đọc là "${question.kana.romaji}".';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizPrompt(
          hint: 'Đọc là gì?',
          center: true,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(question.character,
                    semanticsLabel: 'Chữ ${question.character}',
                    style: AppTypography.japaneseDisplay(size: 88, color: colors.textPrimary).copyWith(height: 1.15)),
              ),
              SizedBox(
                height: 44,
                child: answered
                    ? CozyIconButton(
                        icon: CozyIcon.speaker,
                        tooltip: 'Nghe phát âm',
                        color: colors.primary,
                        onPressed: () => pronounce(context, text: question.character, hint: 'Cách đọc đã hiện ở dưới.'),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        QuizChoices(
          choices: question.choices,
          large: true,
          stateOf: (index) => QuizChoiceState.of(index: index, picked: picked, answer: question.answer),
          onPick: answered ? null : onPick,
        ),
        if (answered) ...[
          const SizedBox(height: AppSpacing.lg),
          QuizFeedback(
            correct: correct,
            title: correct ? 'Đúng rồi: $reading' : 'Chưa đúng: $reading',
            detail: !correct && mnemonic != null ? 'Mẹo nhớ: $mnemonic' : null,
          ),
        ],
      ],
    );
  }
}
