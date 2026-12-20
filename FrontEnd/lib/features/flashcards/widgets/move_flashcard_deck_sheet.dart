import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/flashcard_deck.dart';
import '../models/flashcard_deck_outline.dart';
import '../providers/flashcard_provider.dart';

/// Chọn bộ để chuyển [deck] vào, hoặc đưa nó ra ngoài cùng. Thẻ và số lượt học
/// giữ nguyên.
Future<void> showMoveFlashcardDeckSheet(BuildContext context, FlashcardDeck deck) async {
  final provider = context.read<FlashcardProvider>();
  final messenger = ScaffoldMessenger.of(context);
  provider.loadOutline();

  final target = await showModalBottomSheet<_Target>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _MoveSheet(deck: deck),
  );
  if (target == null) return;

  final error = await provider.moveDeck(deck.id, target.id);
  messenger.showSnackBar(SnackBar(
    content: Text(error ?? (target.id == null ? 'Đã đưa ra ngoài cùng' : 'Đã chuyển vào "${target.title}"')),
    backgroundColor: error == null ? AppColors.successStrong : AppColors.errorStrong,
  ));
}

class _Target {
  const _Target(this.id, this.title);

  final String? id;
  final String title;
}

class _MoveSheet extends StatelessWidget {
  const _MoveSheet({required this.deck});

  final FlashcardDeck deck;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FlashcardProvider>();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.md),
            child: Text(
              'Chuyển "${deck.title}" vào',
              style: AppTypography.ui(
                  size: AppTypography.title, weight: FontWeight.w800, color: context.colors.textPrimary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Flexible(
            child: AsyncView<List<FlashcardDeck>>(
              state: provider.outline,
              onRetry: provider.loadOutline,
              builder: (context, decks) => _targets(context, moveTargets(deck, decks)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _targets(BuildContext context, List<FlashcardDeckNode> nodes) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
        children: [
          if (deck.parentId != null)
            ListTile(
              leading: const IconSquare(Icons.vertical_align_top),
              title: const Text('Ngoài cùng'),
              subtitle: const Text('Không nằm trong bộ nào'),
              onTap: () => Navigator.pop(context, const _Target(null, '')),
            ),
          for (final node in nodes)
            ListTile(
              leading: const IconSquare(Icons.style_outlined),
              title: Text(node.deck.title),
              subtitle: node.path.isEmpty ? null : Text(node.path.join(' › ')),
              onTap: () => Navigator.pop(context, _Target(node.deck.id, node.deck.title)),
            ),
          if (nodes.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Chưa có bộ nào nhận được bộ này. Hãy tạo một bộ lớn trước, ví dụ "Bài 28". '
                'Bộ thẻ lồng được tối đa ${FlashcardDeck.maxDepth} tầng.',
                style: AppTypography.ui(
                    size: AppTypography.bodySmall, color: context.colors.textSecondary, height: 1.5),
              ),
            ),
        ],
      );
}
