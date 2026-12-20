import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/flashcard_deck.dart';
import '../providers/flashcard_provider.dart';

/// Vào học một bộ, gồm cả thẻ của các bộ con bên trong.
Future<void> startDeckStudy(BuildContext context, FlashcardDeck deck) async {
  final provider = context.read<FlashcardProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final result = await provider.openStudy(deck);
  if (result == null || !context.mounted) return;
  final ready = result.valueOrNull;
  if (ready == null) {
    messenger.showSnackBar(
      SnackBar(content: Text(result.errorOrNull!), backgroundColor: AppColors.errorStrong),
    );
    return;
  }
  provider.recordStudy(deck.id);
  // `extra` mang theo bộ thẻ; mở thẳng URL này thì route tự đưa về
  // trang bộ thẻ vì không có gì để khôi phục.
  context.push('/flashcards/${deck.id}/study', extra: ready);
}

/// "24 thẻ · 3 bộ con · đã học 2 lần"; phần bằng không thì bỏ, trừ số thẻ.
String deckSummary(FlashcardDeck deck) => [
      '${deck.treeCardCount} thẻ',
      if (deck.deckCount > 0) '${deck.deckCount} bộ con',
      if (deck.studyCount > 0) 'đã học ${deck.studyCount} lần',
    ].join(' · ');

/// Một bộ thẻ trong danh sách ngoài cùng hoặc trong bộ chứa nó.
class FlashcardDeckCard extends StatelessWidget {
  const FlashcardDeckCard({super.key, required this.deck});

  final FlashcardDeck deck;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final description = deck.description;
    final opening = context.select<FlashcardProvider, bool>((provider) => provider.openingStudyId == deck.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: () => context.push('/flashcards/${deck.id}'),
        radius: 18,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            const _DeckStackMark(),
            AppGap.md,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deck.title,
                    style: AppTypography.ui(
                        size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (description != null && description.isNotEmpty)
                    Text(
                      description,
                      style: AppTypography.ui(size: AppTypography.caption + 1, color: colors.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  AppGap.xs,
                  Text(
                    deckSummary(deck),
                    style: AppTypography.ui(
                        size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            if (deck.treeCardCount > 0) ...[
              AppGap.sm,
              CozyOutlineButton(
                label: opening ? 'Đang mở…' : 'Học',
                height: 40,
                fontSize: AppTypography.bodySmall,
                onPressed: opening ? null : () => startDeckStudy(context, deck),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hai tấm thẻ xếp lệch nhau — dấu hiệu "bộ thẻ" nhẹ hơn một icon đặc.
class _DeckStackMark extends StatelessWidget {
  const _DeckStackMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget card(Color fill, double angle) => Transform.rotate(
          angle: angle,
          child: Container(
            width: 30,
            height: 38,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: colors.border, width: 1.5),
            ),
          ),
        );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            card(colors.surfaceVariant, -0.16),
            card(colors.tint, 0.08),
          ],
        ),
      ),
    );
  }
}
