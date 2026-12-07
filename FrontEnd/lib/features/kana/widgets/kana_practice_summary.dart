import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/kana_quiz.dart';

/// Cuối lượt luyện mặt chữ: số câu đúng, hàng vừa luyện đã thuộc mấy chữ, các
/// chữ còn đọc sai, và hai lối đi tiếp.
class KanaPracticeSummary extends StatelessWidget {
  const KanaPracticeSummary({
    super.key,
    required this.correct,
    required this.total,
    required this.rowLabel,
    required this.rowLearned,
    required this.rowSize,
    required this.missed,
    required this.onAgain,
    required this.onDone,
    this.saveError,
  });

  final int correct;
  final int total;
  final String rowLabel;
  final int rowLearned;
  final int rowSize;
  final List<KanaQuestion> missed;
  final VoidCallback onAgain;
  final VoidCallback onDone;
  final String? saveError;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final rowDone = rowLearned == rowSize;
    // Cùng một chữ có thể sai hai lần trong lượt: liệt kê mỗi chữ một lần.
    final missedOnce = {for (final question in missed) question.character: question.kana.romaji};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: YuzuMascot(
            size: 120,
            mood: missed.isEmpty ? YuzuMood.happy : YuzuMood.curious,
            semanticLabel: missed.isEmpty ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
          ),
        ),
        AppGap.md,
        Text('$correct/$total câu đúng',
            textAlign: TextAlign.center,
            style: AppTypography.heroDisplay(size: 28).copyWith(color: calm.textPrimary)),
        AppGap.xs,
        Text(
          rowDone ? 'Đã thuộc cả hàng $rowLabel.' : 'Hàng $rowLabel: đã thuộc $rowLearned/$rowSize chữ.',
          textAlign: TextAlign.center,
          style: AppTypography.ui(size: 15, color: calm.textSecondary, height: 1.4),
        ),
        if (missedOnce.isNotEmpty) ...[
          AppGap.lg,
          Text('Còn đọc nhầm', style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: calm.textPrimary)),
          AppGap.sm,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final MapEntry(key: character, value: romaji) in missedOnce.entries)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(color: calm.reminder, borderRadius: AppRadius.mdAll),
                  child: Text('$character  $romaji',
                      style: AppTypography.ui(size: 16, weight: FontWeight.w700, color: calm.textPrimary)),
                ),
            ],
          ),
        ],
        if (saveError != null) ...[
          AppGap.md,
          Text(saveError!, style: AppTypography.ui(size: 13, color: context.colors.error, height: 1.4)),
        ],
        AppGap.xl,
        FilledButton.icon(
          onPressed: onAgain,
          style: FilledButton.styleFrom(
            backgroundColor: calm.green,
            foregroundColor: calm.onGreen,
            minimumSize: const Size.fromHeight(52),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
          ),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(rowDone ? 'Luyện hàng tiếp theo' : 'Luyện lại hàng này'),
        ),
        AppGap.sm,
        OutlinedButton(onPressed: onDone, child: const Text('Về bảng chữ cái')),
      ],
    );
  }
}
