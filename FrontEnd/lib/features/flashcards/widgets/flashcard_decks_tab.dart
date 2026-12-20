import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/flashcard_deck.dart';
import '../providers/flashcard_provider.dart';
import 'flashcard_deck_card.dart';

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
          itemBuilder: (context, deck) => FlashcardDeckCard(deck: deck),
        ),
      ),
    );
  }
}
