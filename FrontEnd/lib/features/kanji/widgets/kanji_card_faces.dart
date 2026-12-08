import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/kanji.dart';

/// Mặt trước thẻ Kanji: chỉ có chữ — người học tự nhớ âm đọc và nghĩa.
class KanjiCardFront extends StatelessWidget {
  const KanjiCardFront({super.key, required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (kanji.level != null) SoftPill(kanji.level!),
        const SizedBox(height: AppSpacing.md),
        Text(kanji.character,
            textAlign: TextAlign.center,
            style: AppTypography.japaneseDisplay(size: 92, weight: FontWeight.w700, color: colors.textPrimary)
                .copyWith(height: 1.2)),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Nhớ âm đọc và nghĩa rồi chạm để lật thẻ',
          textAlign: TextAlign.center,
          style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// Mặt sau thẻ Kanji: Hán Việt, Âm Hán (onyomi), Âm Kun (kunyomi), nghĩa và
/// một từ ví dụ.
class KanjiCardBack extends StatelessWidget {
  const KanjiCardBack({super.key, required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final example = kanji.examples.isEmpty ? null : kanji.examples.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(kanji.character,
            textAlign: TextAlign.center,
            style: AppTypography.japaneseDisplay(size: 56, weight: FontWeight.w700, color: colors.textPrimary)
                .copyWith(height: 1.2)),
        if (kanji.hanviet?.isNotEmpty ?? false) ...[
          const SizedBox(height: AppSpacing.xs),
          Center(child: HanVietTag(kanji.hanviet!)),
        ],
        const SizedBox(height: AppSpacing.md),
        if (kanji.onyomi.isNotEmpty) _Reading(label: 'Âm Hán', value: kanji.onyomi.join('、')),
        if (kanji.kunyomi.isNotEmpty) _Reading(label: 'Âm Kun', value: kanji.kunyomi.join('、')),
        if (kanji.meaning?.isNotEmpty ?? false) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(kanji.meaning!,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: 22, weight: FontWeight.w700, color: colors.textPrimary, height: 1.27)),
        ],
        if (example != null) ...[
          const SizedBox(height: 18),
          DashedRule(color: colors.border),
          const SizedBox(height: 14),
          Text('${example.word}（${example.hiragana}）',
              style: AppTypography.japaneseDisplay(size: 18, weight: FontWeight.w400, color: colors.textPrimary)
                  .copyWith(height: 1.55)),
          Text(example.meaning,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.43)),
        ],
      ],
    );
  }
}

/// Một dòng âm đọc: nhãn nhỏ viết hoa bên trái, âm đọc tiếng Nhật bên phải.
class _Reading extends StatelessWidget {
  const _Reading({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: colors.textSecondary)),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(value,
                style: AppTypography.japaneseDisplay(size: 17, weight: FontWeight.w500, color: colors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
