import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/flashcard_deck.dart';
import '../providers/flashcard_provider.dart';
import '../widgets/flashcard_card_item.dart';
import '../widgets/flashcard_deck_card.dart';
import '../widgets/flashcard_deck_dialogs.dart';
import '../widgets/flashcard_deck_header.dart';
import '../widgets/move_flashcard_deck_sheet.dart';

class FlashcardDeckDetailScreen extends StatefulWidget {
  const FlashcardDeckDetailScreen({super.key, required this.deckId});

  final String deckId;

  @override
  State<FlashcardDeckDetailScreen> createState() => _FlashcardDeckDetailScreenState();
}

class _FlashcardDeckDetailScreenState extends State<FlashcardDeckDetailScreen> {
  bool _wasCovered = false;

  @override
  void initState() {
    super.initState();
    _loadAfterFrame();
  }

  /// Quay lại từ trang khác (một bộ con, form thêm thẻ): lấy lại số thẻ và danh
  /// sách bộ con, vì chúng có thể vừa đổi.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final covered = !(ModalRoute.isCurrentOf(context) ?? true);
    if (_wasCovered && !covered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<FlashcardProvider>().refreshDetail(widget.deckId);
      });
    }
    _wasCovered = covered;
  }

  @override
  void didUpdateWidget(FlashcardDeckDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deckId != widget.deckId) _loadAfterFrame();
  }

  /// Sau khung hình: đang dựng cây thì provider chưa được phép báo thay đổi.
  void _loadAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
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
          PopupMenuButton<void Function(BuildContext, FlashcardDeck)>(
            tooltip: 'Thao tác khác',
            onSelected: (action) => action(context, deck),
            itemBuilder: (context) => const [
              PopupMenuItem(value: showMoveFlashcardDeckSheet, child: Text('Chuyển vào bộ khác')),
              PopupMenuItem(value: showDeleteFlashcardDeckDialog, child: Text('Xoá bộ thẻ')),
            ],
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
          : _AddButtons(deck: deck),
    );
  }
}

/// "Thêm bộ con" chỉ hiện khi còn tầng để lồng.
class _AddButtons extends StatelessWidget {
  const _AddButtons({required this.deck});

  final FlashcardDeck deck;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (deck.canHaveChildren) ...[
            FloatingActionButton.extended(
              heroTag: 'add-child-deck',
              backgroundColor: context.colors.surface,
              foregroundColor: context.colors.textPrimary,
              onPressed: () => context.push('/flashcards/new?parent=${deck.id}'),
              icon: const LineIcon(CozyIcon.plus, size: 20, strokeWidth: 2.2),
              label: const Text('Thêm bộ con'),
            ),
            AppGap.md,
          ],
          FloatingActionButton.extended(
            onPressed: () => context.push('/flashcards/${deck.id}/cards/new'),
            icon: const LineIcon(CozyIcon.plus, size: 20, strokeWidth: 2.2),
            label: const Text('Thêm thẻ'),
          ),
        ],
      );
}

class _CardList extends StatelessWidget {
  const _CardList({required this.deck});

  final FlashcardDeck deck;

  /// Đầu bộ thẻ cuộn cùng danh sách, để chữ phóng to trên máy thấp vẫn còn
  /// chỗ cho thẻ.
  @override
  Widget build(BuildContext context) {
    final cards = deck.cards;
    final hasChildren = deck.children.isNotEmpty;
    final top = [
      FlashcardDeckHeader(deck: deck),
      const SizedBox(height: AppSpacing.lg),
      if (hasChildren) const _Section('Bộ con'),
      for (final child in deck.children)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: FlashcardDeckCard(deck: child),
        ),
      if (hasChildren && cards.isNotEmpty) const _Section('Thẻ trong bộ này'),
      if (!hasChildren && cards.isEmpty)
        EmptyStateView(
          title: 'Chưa có thẻ nào',
          message: deck.canHaveChildren
              ? 'Thêm thẻ đầu tiên, hoặc chia thành bộ con như Phần nghe, Từ vựng, Ngữ pháp.'
              : 'Thêm thẻ đầu tiên của bạn!',
          icon: Icons.style_outlined,
        ),
    ];
    return ListView.builder(
      // Chừa đáy cho các nút nổi, để mục cuối không bị che.
      padding: const EdgeInsets.only(bottom: 160),
      itemCount: top.length + cards.length,
      itemBuilder: (context, index) {
        if (index < top.length) return top[index];
        final position = index - top.length;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: FlashcardCardItem(card: cards[position], index: position, deckId: deck.id),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
        child: SectionLabel(label),
      );
}
