import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kana_quiz.dart';

/// Một câu luyện mặt chữ: chữ to, bốn cách đọc xếp hai hàng. Chọn xong thì
/// đánh dấu đúng/sai ngay trên lựa chọn và mở nút nghe — nghe trước là lộ đáp án.
///
/// Cùng cách phản hồi với Cầu Hán Việt: viền và dấu nhỏ, không đổi màu cả màn.
class KanaQuestionView extends StatelessWidget {
  const KanaQuestionView({super.key, required this.question, required this.picked, required this.onPick});

  final KanaQuestion question;
  final int? picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final answered = picked != null;
    final correct = picked == question.answer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          decoration: BoxDecoration(
            color: calm.card,
            borderRadius: AppRadius.xlAll,
            border: Border.all(color: calm.cardBorder),
          ),
          child: Column(
            children: [
              Text(question.character,
                  semanticsLabel: 'Chữ ${question.character}',
                  style: AppTypography.japaneseDisplay(size: 72, color: calm.textPrimary).copyWith(height: 1.15)),
              if (answered)
                IconButton(
                  tooltip: 'Nghe phát âm',
                  onPressed: () => pronounce(context, text: question.character, hint: 'Cách đọc đã hiện ở dưới.'),
                  icon: Icon(Icons.volume_up_rounded, color: calm.textSecondary),
                ),
            ],
          ),
        ),
        AppGap.lg,
        Text('Đọc là gì?', style: AppTypography.ui(size: 15, weight: FontWeight.w700, color: calm.textSecondary)),
        AppGap.sm,
        for (var first = 0; first < question.choices.length; first += 2) ...[
          if (first > 0) AppGap.sm,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = first; index < first + 2; index++) ...[
                if (index > first) AppGap.sm,
                Expanded(
                  child: index < question.choices.length
                      ? _Choice(
                          text: question.choices[index],
                          state: !answered
                              ? _ChoiceState.open
                              : index == question.answer
                                  ? _ChoiceState.correct
                                  : index == picked
                                      ? _ChoiceState.wrong
                                      : _ChoiceState.faded,
                          onTap: answered ? null : () => onPick(index),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
        if (answered) ...[
          AppGap.md,
          Semantics(
            liveRegion: true,
            child: Text(
              correct
                  ? 'Đúng rồi: ${question.character} đọc là "${question.kana.romaji}".'
                  : 'Chưa đúng: ${question.character} đọc là "${question.kana.romaji}".',
              style: AppTypography.ui(
                  size: 15, weight: FontWeight.w800, color: correct ? calm.green : calm.today, height: 1.4),
            ),
          ),
        ],
      ],
    );
  }
}

enum _ChoiceState { open, correct, wrong, faded }

class _Choice extends StatelessWidget {
  const _Choice({required this.text, required this.state, required this.onTap});

  final String text;
  final _ChoiceState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final (border, icon) = switch (state) {
      _ChoiceState.correct => (calm.green, Icons.check_circle_rounded),
      _ChoiceState.wrong => (calm.today, Icons.cancel_rounded),
      _ => (calm.cardBorder, null),
    };

    return Opacity(
      opacity: state == _ChoiceState.faded ? 0.55 : 1,
      child: Material(
        color: calm.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.buttonAll,
          side: BorderSide(color: border, width: icon == null ? 1 : 2),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(text,
                        textAlign: TextAlign.center,
                        style: AppTypography.ui(size: 18, weight: FontWeight.w700, color: calm.textPrimary)),
                  ),
                  if (icon != null) ...[
                    AppGap.xs,
                    Icon(icon, color: border, size: 20),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
