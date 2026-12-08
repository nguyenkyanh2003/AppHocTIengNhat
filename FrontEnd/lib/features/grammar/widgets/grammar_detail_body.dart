import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../models/grammar.dart';
import 'grammar_detail_section.dart';

/// Nội dung một bài ngữ pháp: tiêu đề và mẫu câu, nghĩa, cách dùng, ví dụ và
/// lượt xem — mỗi mục một tờ giấy, nhãn mục viết hoa nhỏ như các màn khác.
class GrammarDetailBody extends StatelessWidget {
  const GrammarDetailBody({super.key, required this.grammar});

  final Grammar grammar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final explanation = grammar.explanation;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LevelBadge(grammar.level),
                const SizedBox(height: AppSpacing.md),
                Text(grammar.title, style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Pattern: ${grammar.pattern}',
                  style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.primaryStrong),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GrammarDetailSection(title: 'Ý nghĩa', content: grammar.meaning),
                if (explanation != null && explanation.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  GrammarDetailSection(title: 'Giải thích', content: explanation),
                ],
                if (grammar.examples.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const SectionLabel('Ví dụ'),
                  const SizedBox(height: AppSpacing.sm),
                  for (final (index, example) in grammar.examples.indexed)
                    _ExampleCard(number: index + 1, text: example),
                ],
                const SizedBox(height: AppSpacing.xl),
                DoneStatRow(stats: [
                  DoneStat('${grammar.viewCount}', 'Lượt xem'),
                  DoneStat(grammar.level, 'Cấp độ'),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CozyPanel(
        radius: 16,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: 'Ví dụ $number',
              excludeSemantics: true,
              child: SizedBox(
                width: 26,
                child: Text(
                  '$number',
                  style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textDisabled),
                ),
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: AppTypography.ui(size: AppTypography.body, color: colors.textPrimary, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
