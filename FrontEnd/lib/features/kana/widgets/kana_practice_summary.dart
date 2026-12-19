import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/kana_quiz.dart';
import 'kana_guest_invite.dart';

/// Cuối lượt luyện mặt chữ — cùng khoảnh khắc "xong rồi" với các phiên học
/// khác: Yuzu giữa vầng cát (thuộc cả hàng thì đóng dấu chữ đầu hàng), số câu
/// đúng, hàng vừa luyện đã thuộc mấy chữ, các chữ còn đọc nhầm, hai lối đi tiếp.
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
    final colors = context.colors;
    final rowDone = rowLearned == rowSize;
    // Cùng một chữ có thể sai hai lần trong lượt: liệt kê mỗi chữ một lần.
    final missedOnce = {for (final question in missed) question.character: question.kana.romaji};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoneHero(
          pose: missed.isEmpty ? YuzuPose.cheer : YuzuPose.sit,
          stamp: rowDone ? rowLabel : null,
          height: 220,
          semanticLabel: missed.isEmpty ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
        ),
        DoneHeadline(kicker: 'Luyện hàng $rowLabel', title: '$correct/$total câu đúng'),
        DoneNote(rowDone ? 'Đã thuộc cả hàng $rowLabel.' : 'Hàng $rowLabel: đã thuộc $rowLearned/$rowSize chữ.'),
        if (missedOnce.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Còn đọc nhầm'),
          const SizedBox(height: 10),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final MapEntry(key: character, value: romaji) in missedOnce.entries)
                CozyPanel(
                  radius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: '$character  ',
                          style: AppTypography.japaneseDisplay(
                              size: 22, weight: FontWeight.w700, color: colors.textPrimary)),
                      TextSpan(text: romaji),
                    ]),
                    style: AppTypography.ui(
                        size: AppTypography.body, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                ),
            ],
          ),
        ],
        if (saveError != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(saveError!, style: AppTypography.ui(size: 13, color: colors.readable(colors.error), height: 1.4)),
        ],
        const KanaGuestInvite(),
        const SizedBox(height: AppSpacing.xl),
        DoneActions(
          primary: rowDone ? 'Luyện hàng tiếp theo' : 'Luyện lại hàng này',
          primaryIcon: rowDone ? CozyIcon.arrowRight : CozyIcon.undo,
          onPrimary: onAgain,
          secondary: 'Về bảng chữ cái',
          onSecondary: onDone,
        ),
      ],
    );
  }
}
