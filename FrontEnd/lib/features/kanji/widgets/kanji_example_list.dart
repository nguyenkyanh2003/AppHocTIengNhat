import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kanji.dart';

/// Các từ có chứa chữ: mỗi từ một thẻ giấy — từ, nghĩa, cách đọc và nút nghe.
/// Chữ đang xem trong từ được gạch chân cát để mắt bắt ngay.
class KanjiExampleList extends StatelessWidget {
  const KanjiExampleList({super.key, required this.examples, this.character});

  final List<KanjiExample> examples;

  /// Chữ đang xem, để đánh dấu trong từng từ.
  final String? character;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(2, 0, 2, 8),
          child: SectionLabel('Từ chứa chữ này', size: 12),
        ),
        for (final (index, example) in examples.indexed) ...[
          if (index > 0) const SizedBox(height: 6),
          _ExampleRow(example: example, character: character),
        ],
      ],
    );
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({required this.example, this.character});

  final KanjiExample example;
  final String? character;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = AppTypography.japaneseDisplay(size: 22, color: colors.textPrimary)
        .copyWith(fontWeight: FontWeight.w700, height: 1.4);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64),
            child: Text.rich(
              TextSpan(children: [
                for (final char in example.word.characters)
                  TextSpan(
                    text: char,
                    style: char == character
                        ? base.copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: colors.sand,
                            decorationThickness: 2.5,
                          )
                        : null,
                  ),
              ]),
              style: base,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(example.meaning,
                    style: AppTypography.ui(
                        size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textPrimary, height: 1.4)),
                if (example.hiragana.isNotEmpty)
                  Text(example.hiragana,
                      style: AppTypography.japaneseDisplay(size: AppTypography.bodySmall, color: colors.textSecondary)
                          .copyWith(height: 1.4)),
              ],
            ),
          ),
          CozyIconButton(
            icon: CozyIcon.speaker,
            tooltip: 'Nghe ${example.word}',
            color: colors.primary,
            iconSize: 20,
            onPressed: () => pronounce(
              context,
              text: example.hiragana.isNotEmpty ? example.hiragana : example.word,
              quiet: true,
            ),
          ),
        ],
      ),
    );
  }
}
