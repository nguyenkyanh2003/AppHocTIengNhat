import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/kanji.dart';

/// Cách đọc của chữ: Âm On (onyomi) và Âm Kun (kunyomi) đặt cạnh nhau, mỗi
/// loại một ô, cách nhau bằng đường kẻ mảnh.
class KanjiReadingsCard extends StatelessWidget {
  const KanjiReadingsCard({super.key, required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cells = [
      if (kanji.onyomi.isNotEmpty) ('Âm On', kanji.onyomi.join('・')),
      if (kanji.kunyomi.isNotEmpty) ('Âm Kun', kanji.kunyomi.join('・')),
    ];

    return Container(
      decoration: kanjiSectionDecoration(context),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (label, value)) in cells.indexed)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    border: index == cells.length - 1 ? null : Border(right: BorderSide(color: colors.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: AppTypography.ui(
                              size: AppTypography.caption, weight: FontWeight.w800, color: colors.textSecondary)),
                      const SizedBox(height: 2),
                      Text(value,
                          style: AppTypography.japaneseDisplay(size: 22, color: colors.textPrimary)
                              .copyWith(fontWeight: FontWeight.w500, height: 1.4)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Khối nội dung của trang Kanji: giấy trắng ngà, viền mảnh, không bóng.
BoxDecoration kanjiSectionDecoration(BuildContext context) => BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: context.colors.border),
    );
