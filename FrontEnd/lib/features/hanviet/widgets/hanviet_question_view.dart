import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/hanviet.dart';

/// Một câu đoán nghĩa: chữ to, âm Hán Việt làm cầu, bốn nghĩa để chọn. Chọn
/// xong thì đánh dấu đúng/sai ngay trên lựa chọn và hiện lời giải thích.
///
/// Giữ dịu như các phiên học khác: viền và dấu nhỏ, không đổi màu cả màn.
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
    final calm = CalmColors.of(context);
    final answered = picked != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
          decoration: BoxDecoration(
            color: calm.card,
            borderRadius: AppRadius.xlAll,
            border: Border.all(color: calm.cardBorder),
          ),
          child: Column(
            children: [
              Text(question.word,
                  textAlign: TextAlign.center,
                  style: AppTypography.japaneseDisplay(size: 44, color: calm.textPrimary)),
              // Cách đọc chỉ hiện sau khi chọn: câu này luyện đoán qua âm Hán
              // Việt, không phải qua kana.
              // Cách đọc và nút nghe chỉ hiện sau khi chọn: nghe trước là lộ
              // cách đọc, và câu hỏi thành đoán theo âm Nhật thay vì Hán Việt.
              if (answered && question.reading.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(question.reading,
                          style: AppTypography.japaneseReading(color: calm.textSecondary)),
                    ),
                    IconButton(
                      tooltip: 'Nghe phát âm',
                      onPressed: () => pronounce(context,
                          text: question.reading, hint: 'Câu hỏi vẫn làm được bằng mắt.'),
                      icon: Icon(Icons.volume_up_rounded, color: calm.textSecondary),
                    ),
                  ],
                ),
              AppGap.md,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                decoration: BoxDecoration(color: calm.hero, borderRadius: AppRadius.pillAll),
                child: Text(question.hanviet,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(size: 16, weight: FontWeight.w800, color: calm.onHero, letterSpacing: 1.2)),
              ),
            ],
          ),
        ),
        AppGap.lg,
        Text('Nghĩa là gì?', style: AppTypography.ui(size: 15, weight: FontWeight.w700, color: calm.textSecondary)),
        AppGap.sm,
        for (final (index, choice) in question.choices.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _ChoiceTile(
              text: choice,
              state: !answered
                  ? _ChoiceState.open
                  : index == question.answer
                      ? _ChoiceState.correct
                      : index == picked
                          ? _ChoiceState.wrong
                          : _ChoiceState.faded,
              onTap: answered ? null : () => onPick(index),
            ),
          ),
        if (answered) ...[
          AppGap.xs,
          _Explanation(question: question, correct: picked == question.answer),
        ],
      ],
    );
  }
}

enum _ChoiceState { open, correct, wrong, faded }

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.text, required this.state, required this.onTap});

  final String text;
  final _ChoiceState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final (border, icon, iconColor) = switch (state) {
      _ChoiceState.correct => (calm.green, Icons.check_circle_rounded, calm.green),
      _ChoiceState.wrong => (calm.today, Icons.cancel_rounded, calm.today),
      _ => (calm.cardBorder, null, null),
    };

    return Opacity(
      opacity: state == _ChoiceState.faded ? 0.55 : 1,
      child: Material(
        color: calm.card,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.buttonAll,
          side: BorderSide(color: border, width: state == _ChoiceState.open || state == _ChoiceState.faded ? 1 : 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(text,
                        style: AppTypography.ui(size: 16, weight: FontWeight.w600, color: calm.textPrimary, height: 1.35)),
                  ),
                  if (icon != null) ...[
                    AppGap.sm,
                    Icon(icon, color: iconColor, size: 22),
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

class _Explanation extends StatelessWidget {
  const _Explanation({required this.question, required this.correct});

  final HanvietQuestion question;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final trap = question.isTrap;
    final title = switch ((correct, trap)) {
      (true, true) => 'Đúng — bạn đã tránh được bẫy!',
      (true, false) => 'Đúng rồi',
      (false, true) => 'Đây là một bẫy Hán Việt',
      (false, false) => 'Chưa đúng',
    };

    return Container(
      padding: AppSpacing.page,
      decoration: BoxDecoration(
        color: trap ? calm.reminder : calm.hero,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTypography.ui(
                  size: 15, weight: FontWeight.w800, color: trap ? calm.today : calm.onHero)),
          AppGap.xs,
          Text(question.explanation,
              style: AppTypography.ui(size: 14, color: trap ? calm.textPrimary : calm.onHero, height: 1.45)),
        ],
      ),
    );
  }
}
