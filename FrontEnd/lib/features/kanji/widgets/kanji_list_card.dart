import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/kanji.dart';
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
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: context.colors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: () {
            context.push('/kanji/${kanji.id}');
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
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
                      if (kanji.hanviet != null)
                        Text(
                          kanji.hanviet!,
                          style: TextStyle(
                            fontSize: AppTypography.subtitle,
                            fontWeight: FontWeight.bold,
                            color: context.colors.textPrimary,
                          ),
                        ),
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
                                  color: context.colors.primarySoft,
                                  borderRadius: BorderRadius.circular(8),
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
                          if (kanji.onyomi.isNotEmpty &&
                              kanji.kunyomi.isNotEmpty)
                            const SizedBox(width: 8),
                          if (kanji.kunyomi.isNotEmpty)
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Âm Kun: ${kanji.kunyomi.join(", ")}',
                                  style: TextStyle(
                                    fontSize: AppTypography.caption,
                                    color: context.colors
                                        .readable(AppColors.success),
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
        ),
      ),
    );
  }
}
