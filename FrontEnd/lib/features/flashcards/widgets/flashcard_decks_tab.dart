import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/flashcard_deck.dart';
import '../providers/flashcard_provider.dart';

/// Danh sách bộ thẻ của người dùng.
///
/// Nằm trong feature `flashcards` vì nó sở hữu model, provider và điều hướng
/// của bộ thẻ; màn từ vựng chỉ nhúng widget này vào một tab.
class FlashcardDecksTab extends StatelessWidget {
  const FlashcardDecksTab({super.key, required this.onCreateDeck});

  final VoidCallback onCreateDeck;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FlashcardProvider>();
    return AsyncView<List<FlashcardDeck>>(
      state: provider.decks,
      onRetry: provider.loadDecks,
      isEmpty: (decks) => decks.isEmpty,
      emptyTitle: 'Chưa có bộ thẻ nào',
      emptyMessage: 'Tạo bộ thẻ để học từ vựng theo cách riêng của bạn.',
      emptyIcon: Icons.style_outlined,
      emptyAction: CozyPrimaryButton(
        label: 'Tạo bộ thẻ đầu tiên',
        leadingIcon: CozyIcon.plus,
        height: 48,
        fontSize: AppTypography.body,
        onPressed: onCreateDeck,
      ),
      builder: (context, decks) => RefreshIndicator(
        onRefresh: provider.loadDecks,
        child: PagedListView<FlashcardDeck>(
          items: decks,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          hasMore: provider.hasMore,
          isLoadingMore: provider.isLoadingMore,
          loadMoreError: provider.loadMoreError,
          onLoadMore: provider.loadMore,
          itemBuilder: (context, deck) => _DeckCard(deck: deck),
        ),
      ),
    );
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({required this.deck});

  final FlashcardDeck deck;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final description = deck.description;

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
                    maxLines: 1,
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
                    '${deck.cardCount} thẻ · đã học ${deck.studyCount} lần',
                    style: AppTypography.ui(
                        size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            if (deck.cardCount > 0) ...[
              AppGap.sm,
              CozyOutlineButton(
                label: 'Học',
                height: 40,
                fontSize: AppTypography.bodySmall,
                onPressed: () => context.push('/flashcards/${deck.id}/study', extra: deck),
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
