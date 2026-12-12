import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/flashcard_deck.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import 'flashcard_deck_dialogs.dart';

/// Một thẻ trong bộ.
class FlashcardCardItem extends StatelessWidget {
  const FlashcardCardItem({
    super.key,
    required this.card,
    required this.index,
    required this.deckId,
  });

  final FlashcardCard card;
  final int index;
  final String deckId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final subtext = card.frontSubtext;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: () => _showEditCardDialog(context, card),
        radius: 18,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '${index + 1}',
                style: AppTypography.ui(
                    size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textDisabled),
              ),
            ),
            AppGap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.front,
                    style: AppTypography.ui(
                        size: AppTypography.subtitle, weight: FontWeight.w700, color: colors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtext != null && subtext.isNotEmpty)
                    Text(
                      subtext,
                      style: AppTypography.japaneseReading(color: colors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  AppGap.xs,
                  Text(
                    card.back,
                    style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Tuỳ chọn thẻ',
              icon: Icon(Icons.more_horiz, color: colors.textSecondary),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      LineIcon(CozyIcon.pencil, size: 18, color: colors.textPrimary),
                      AppGap.sm,
                      const Text('Sửa'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      LineIcon(CozyIcon.close, size: 18, color: colors.error),
                      AppGap.sm,
                      Text('Xoá', style: TextStyle(color: colors.error)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditCardDialog(context, card);
                } else if (value == 'delete') {
                  showDeleteFlashcardDialog(context, card, deckId: deckId);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Lưu thẻ xong provider tự cập nhật bộ đang mở, nên không cần tải lại khi quay về.
  void _showEditCardDialog(BuildContext context, FlashcardCard card) {
    context.push('/flashcards/$deckId/cards/${card.id}/edit', extra: card);
  }
}
