import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/kanji.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import 'add_kanji_to_deck.dart';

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
                  if (kanji.hanviet != null) HanVietTag(kanji.hanviet!, size: 14, underline: 2, flush: true),
                  const SizedBox(height: 4),
                  if (kanji.displayMeaning != null)
                    Text(
                      kanji.isMeaningEnglish ? '${kanji.displayMeaning} (EN)' : kanji.displayMeaning!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(size: AppTypography.bodySmall, color: context.colors.textSecondary),
                    ),
                  const SizedBox(height: 8),
                  // Mỗi nhãn rộng theo chữ của nó, hết chỗ thì xuống dòng: chia đôi
                  // hàng sẽ cắt âm dài ("ガ…") trong khi nửa bên kia còn trống.
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (kanji.onyomi.isNotEmpty)
                        _ReadingTag('Âm On: ${kanji.onyomi.join(', ')}',
                            color: context.colors.primaryStrong, background: context.colors.tint),
                      if (kanji.kunyomi.isNotEmpty)
                        _ReadingTag('Âm Kun: ${kanji.kunyomi.join(', ')}',
                            color: context.colors.textPrimary,
                            background: context.colors.surfaceVariant,
                            border: context.colors.border),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (kanji.level != null) LevelBadge(kanji.level!),
                CozyIconButton(
                  icon: CozyIcon.cards,
                  tooltip: 'Thêm vào bộ thẻ của tôi',
                  color: context.colors.textSecondary,
                  iconSize: 22,
                  strokeWidth: 1.8,
                  onPressed: () => showAddKanjiToDeck(context, kanji),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingTag extends StatelessWidget {
  const _ReadingTag(this.text, {required this.color, required this.background, this.border});

  final String text;
  final Color color;
  final Color background;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.smAll,
          border: border == null ? null : Border.all(color: border!),
        ),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.ui(size: AppTypography.caption, color: color),
        ),
      );
}
