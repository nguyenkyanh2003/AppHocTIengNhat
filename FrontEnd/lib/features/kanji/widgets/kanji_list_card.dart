import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/kanji.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';

/// Một chữ Kanji trong danh sách.
class KanjiListCard extends StatelessWidget {
  const KanjiListCard({
    super.key,
    required this.kanji,
  });

  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        radius: 18,
        onTap: () => context.push('/kanji/${kanji.id}'),
        child: Row(
          children: [
            // Chữ Kanji trên ô giấy kem, như ô vở tập viết.
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: context.colors.border),
              ),
              child: Center(
                child: Text(
                  kanji.character,
                  style: AppTypography.japaneseDisplay(
                    size: 36,
                    color: context.colors.textPrimary,
                  ).copyWith(height: 1),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Thông tin
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kanji.hanviet != null) HanVietTag(kanji.hanviet!, size: 14, underline: 2),
                  const SizedBox(height: 4),
                  if (kanji.displayMeaning != null)
                    Text(
                      kanji.isMeaningEnglish ? '${kanji.displayMeaning} (EN)' : kanji.displayMeaning!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTypography.bodySmall,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (kanji.onyomi.isNotEmpty)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.tint,
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(
                              'Âm Hán: ${kanji.onyomi.join(", ")}',
                              style: TextStyle(
                                fontSize: AppTypography.caption,
                                color: context.colors.primaryStrong,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      if (kanji.onyomi.isNotEmpty && kanji.kunyomi.isNotEmpty) const SizedBox(width: 8),
                      if (kanji.kunyomi.isNotEmpty)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.surfaceVariant,
                              borderRadius: AppRadius.smAll,
                              border: Border.all(color: context.colors.border),
                            ),
                            child: Text(
                              'Âm Kun: ${kanji.kunyomi.join(", ")}',
                              style: TextStyle(
                                fontSize: AppTypography.caption,
                                color: context.colors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            // Level badge
            if (kanji.level != null) LevelBadge(kanji.level!),
          ],
        ),
      ),
    );
  }
}
