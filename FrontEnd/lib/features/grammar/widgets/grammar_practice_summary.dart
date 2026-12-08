import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/grammar.dart';
import '../models/grammar_cloze.dart';

/// Cuối lượt điền mẫu: Yuzu giữa vầng cát, số câu đúng, các mẫu còn nhầm
/// (chạm để xem lại mẫu), và hai lối đi tiếp.
class GrammarPracticeSummary extends StatelessWidget {
  const GrammarPracticeSummary({
    super.key,
    required this.level,
    required this.correct,
    required this.total,
    required this.missed,
    required this.onOpenGrammar,
    required this.onAgain,
    required this.onDone,
  });

  final String level;
  final int correct;
  final int total;
  final List<GrammarCloze> missed;
  final ValueChanged<Grammar> onOpenGrammar;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Mỗi mẫu một dòng dù nhầm ở nhiều câu.
    final missedGrammar = {for (final question in missed) question.grammar.id: question.grammar}.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoneHero(
          pose: missed.isEmpty ? YuzuPose.cheer : YuzuPose.sit,
          stamp: missed.isEmpty ? '文' : null,
          height: 220,
          semanticLabel: missed.isEmpty ? 'Mèo Yuzu chúc mừng bạn' : 'Mèo Yuzu cùng bạn xem lại',
        ),
        DoneHeadline(kicker: 'Điền mẫu $level', title: '$correct/$total câu đúng'),
        DoneNote(missed.isEmpty ? 'Không nhầm mẫu nào ở lượt này.' : 'Xem lại các mẫu còn nhầm rồi luyện lượt khác.'),
        if (missedGrammar.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Semantics(
            header: true,
            child: Text('Mẫu còn nhầm',
                style: AppTypography.ui(size: 17, weight: FontWeight.w800, color: colors.textPrimary)),
          ),
          const SizedBox(height: 10),
          for (final grammar in missedGrammar)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CozyPanel(
                radius: 18,
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 14, AppSpacing.md, 14),
                onTap: () => onOpenGrammar(grammar),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(grammar.title,
                              style: AppTypography.ui(size: 16, weight: FontWeight.w800, color: colors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(grammar.meaning,
                              style: AppTypography.ui(size: 13, color: colors.textSecondary, height: 1.4)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textSecondary),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.xl),
        DoneActions(
          primary: 'Luyện lượt khác $level',
          primaryIcon: CozyIcon.undo,
          onPrimary: onAgain,
          secondary: 'Về danh sách ngữ pháp',
          onSecondary: onDone,
        ),
      ],
    );
  }
}
