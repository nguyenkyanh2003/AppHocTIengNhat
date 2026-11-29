import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/kanji.dart';
import 'kanji_readings_card.dart';

/// Các từ ví dụ có chứa chữ: từ, cách đọc, nghĩa và nút nghe.
class KanjiExampleList extends StatelessWidget {
  const KanjiExampleList({super.key, required this.examples});

  final List<KanjiExample> examples;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text('Từ ví dụ',
                style: AppTypography.ui(size: 18, weight: FontWeight.w800, color: context.colors.textPrimary)),
          ),
          Container(
            padding: const EdgeInsets.only(left: 18, right: 6),
            decoration: kanjiSectionDecoration(context),
            child: Column(
              children: [
                for (final (index, example) in examples.indexed)
                  _ExampleRow(example: example, isLast: index == examples.length - 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({required this.example, required this.isLast});

  final KanjiExample example;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  children: [
                    Text(example.word,
                        style: AppTypography.japaneseDisplay(size: 19, color: colors.textPrimary).copyWith(height: 1.4)),
                    if (example.hiragana.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(example.hiragana, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                      ),
                  ],
                ),
                Text(example.meaning, style: AppTypography.ui(size: 14, color: colors.textPrimary, height: 1.4)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Nghe ${example.word}',
            icon: Icon(Icons.volume_up_outlined, color: colors.primary),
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
