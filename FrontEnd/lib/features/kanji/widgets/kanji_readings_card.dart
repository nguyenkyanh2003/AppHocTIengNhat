import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/kanji.dart';

/// Cách đọc của chữ: Âm Hán (onyomi) và Âm Kun (kunyomi), mỗi loại một dòng.
class KanjiReadingsCard extends StatelessWidget {
  const KanjiReadingsCard({super.key, required this.kanji});

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rows = [
      if (kanji.onyomi.isNotEmpty) ('Âm Hán', kanji.onyomi.join('・')),
      if (kanji.kunyomi.isNotEmpty) ('Âm Kun', kanji.kunyomi.join('・')),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      decoration: kanjiSectionDecoration(context),
      child: Column(
        children: [
          for (final (index, (label, value)) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: index == rows.length - 1 ? null : Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(label,
                        style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.textSecondary)),
                  ),
                  Expanded(
                    child: Text(value,
                        style: AppTypography.japaneseBody(color: colors.textPrimary).copyWith(height: 1.4)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Khối nội dung của trang Kanji: giấy trắng ngà, viền mảnh, không bóng.
BoxDecoration kanjiSectionDecoration(BuildContext context) => BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadius.lgAll,
      border: Border.all(color: context.colors.border),
    );
