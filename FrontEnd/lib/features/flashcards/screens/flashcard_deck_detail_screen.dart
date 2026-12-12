import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/flashcard_deck.dart';
import '../providers/flashcard_provider.dart';
import '../widgets/flashcard_card_item.dart';
import '../widgets/flashcard_deck_dialogs.dart';
import '../widgets/flashcard_deck_header.dart';

class FlashcardDeckDetailScreen extends StatefulWidget {
  const FlashcardDeckDetailScreen({super.key, required this.deckId});

  final String deckId;

  @override
  State<FlashcardDeckDetailScreen> createState() => _FlashcardDeckDetailScreenState();
}

class _FlashcardDeckDetailScreenState extends State<FlashcardDeckDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void didUpdateWidget(FlashcardDeckDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deckId != widget.deckId) _load();
  }

  Future<void> _load() => context.read<FlashcardProvider>().loadDetail(widget.deckId);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FlashcardProvider>().detailOf(widget.deckId);
    final deck = state.valueOrNull;
    return AppScaffold(
      title: 'Chi tiết bộ thẻ',
      actions: [
        if (deck != null) ...[
          IconButton(
            tooltip: 'Sửa bộ thẻ',
            icon: const LineIcon(CozyIcon.pencil, size: 22),
            onPressed: () => showEditFlashcardDeckDialog(context, deck),
          ),
          IconButton(
            tooltip: 'Xoá bộ thẻ',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => showDeleteFlashcardDeckDialog(context, deckId: deck.id),
          ),
        ],
      ],
      body: ContentWidthLimit(
        child: AsyncView<FlashcardDeck>(
          state: state,
          onRetry: _load,
          builder: (context, deck) => _CardList(deck: deck),
        ),
      ),
      // Lưu thẻ xong provider tự cập nhật bộ đang mở, nên không cần tải lại khi quay về.
      floatingActionButton: deck == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push('/flashcards/${deck.id}/cards/new'),
              icon: const LineIcon(CozyIcon.plus, size: 20, strokeWidth: 2.2),
              label: const Text('Thêm thẻ'),
            ),
    );
  }
}

class _CardList extends StatelessWidget {
  const _CardList({required this.deck});

  final FlashcardDeck deck;

  /// Đầu bộ thẻ cuộn cùng danh sách, để chữ phóng to trên máy thấp vẫn còn
  /// chỗ cho thẻ.
  @override
  Widget build(BuildContext context) {
    final cards = deck.cards;
    return ListView.builder(
      // Chừa đáy cho nút "Thêm thẻ" nổi, để thẻ cuối không bị che.
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: cards.isEmpty ? 2 : cards.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return FlashcardDeckHeader(deck: deck);
        if (cards.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xl),
            child: EmptyStateView(
              title: 'Chưa có thẻ nào',
              message: 'Thêm thẻ đầu tiên của bạn!',
              icon: Icons.style_outlined,
            ),
          );
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.lg, index == 1 ? AppSpacing.lg : 0, AppSpacing.lg, 0),
          child: FlashcardCardItem(card: cards[index - 1], index: index - 1, deckId: deck.id),
        );
      },
    );
  }
}
