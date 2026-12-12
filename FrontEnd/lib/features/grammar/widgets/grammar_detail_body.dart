import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/grammar.dart';
import 'grammar_detail_section.dart';

/// Nội dung một bài ngữ pháp, theo thứ tự người học cần: mẫu câu (phần tiếng
/// Nhật của cấu trúc tô màu), nghĩa, cách dùng, ví dụ có nút đọc, bài đầu tiên
/// dạy mẫu này, rồi lối sang phần luyện điền mẫu của cùng cấp.
class GrammarDetailBody extends StatelessWidget {
  const GrammarDetailBody({super.key, required this.grammar});

  final Grammar grammar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final usage = grammar.explanation;
    final examples = grammar.exampleLines;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: LevelBadge(grammar.level)),
          const SizedBox(height: AppSpacing.md),
          Text(grammar.title, style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
          if (grammar.pattern.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            _PatternPanel(pattern: grammar.pattern),
          ],
          const SizedBox(height: AppSpacing.xl),
          GrammarDetailSection(title: 'Ý nghĩa', content: grammar.meaning),
          if (usage != null && usage.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            GrammarDetailSection(title: 'Cách dùng', content: usage),
          ],
          if (examples.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionLabel('Ví dụ'),
            const SizedBox(height: AppSpacing.sm),
            for (final example in examples) _ExampleCard(sentence: example.sentence, meaning: example.meaning),
          ],
          if ((grammar.lessonId, grammar.lessonTitle) case (final id?, final title?)) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionLabel('Học trong bài'),
            const SizedBox(height: AppSpacing.sm),
            CozyPanel(
              onTap: () => context.push('/lessons/$id'),
              radius: AppRadius.lg,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  LineIcon(CozyIcon.book, size: 20, color: colors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: colors.textPrimary),
                    ),
                  ),
                  LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          CozyPrimaryButton(
            label: 'Luyện điền mẫu ${grammar.level}',
            leadingIcon: CozyIcon.pencil,
            onPressed: () => context.push('/grammar/practice?level=${grammar.level}'),
          ),
        ],
      ),
    );
  }
}

/// Mẫu câu trên nền sage nhạt: phần tiếng Nhật của cấu trúc (です, ～ている)
/// tô đậm màu chính, phần giữ chỗ (Danh từ, V-て) để màu chữ thường.
class _PatternPanel extends StatelessWidget {
  const _PatternPanel({required this.pattern});

  final String pattern;

  static final _japanese = RegExp(r'[぀-ヿ㐀-鿿～〜]');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final parts = pattern.split('+').map((part) => part.trim()).where((part) => part.isNotEmpty).toList();
    final base = AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w600, color: colors.textPrimary, height: 1.6);
    return Semantics(
      label: 'Mẫu câu: $pattern',
      excludeSemantics: true,
      child: CozyPanel(
        color: colors.tint,
        borderColor: colors.primary,
        radius: AppRadius.lg,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Mẫu câu'),
            const SizedBox(height: AppSpacing.xs),
            Text.rich(
              TextSpan(children: [
                for (final (index, part) in parts.indexed) ...[
                  if (index > 0) TextSpan(text: ' + ', style: base.copyWith(color: colors.textSecondary)),
                  TextSpan(
                    text: part,
                    style: _japanese.hasMatch(part)
                        ? base.copyWith(color: colors.primaryStrong, fontWeight: FontWeight.w800)
                        : null,
                  ),
                ],
              ]),
              style: base,
            ),
          ],
        ),
      ),
    );
  }
}

/// Một câu ví dụ: câu tiếng Nhật cỡ đọc được, nghĩa bên dưới, nút đọc to.
class _ExampleCard extends StatelessWidget {
  const _ExampleCard({required this.sentence, this.meaning});

  final String sentence;
  final String? meaning;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CozyPanel(
        radius: AppRadius.lg,
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sentence, style: AppTypography.japaneseBody(color: colors.textPrimary)),
                  if (meaning case final meaning?)
                    Text(
                      meaning,
                      style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.5),
                    ),
                ],
              ),
            ),
            CozyIconButton(
              icon: CozyIcon.speaker,
              tooltip: 'Nghe câu ví dụ',
              color: colors.primary,
              iconSize: 20,
              onPressed: () => pronounce(context, text: sentence, quiet: true),
            ),
          ],
        ),
      ),
    );
  }
}
