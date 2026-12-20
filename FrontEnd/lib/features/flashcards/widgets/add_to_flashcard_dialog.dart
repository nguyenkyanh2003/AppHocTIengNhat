import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/flashcard_deck.dart';
import '../models/flashcard_deck_outline.dart';
import '../providers/flashcard_provider.dart';

/// Bảng dưới để thêm một từ vựng hoặc một chữ Kanji vào bộ thẻ có sẵn hoặc một bộ mới.
class AddToFlashcardDialog extends StatefulWidget {
  const AddToFlashcardDialog({super.key, required this.card, this.category = 'vocabulary'});

  final FlashcardCardDraft card;

  /// Loại của bộ mới nếu người học tạo bộ ngay ở đây: `vocabulary` hoặc `kanji`.
  final String category;

  /// Trả `true` khi đã thêm.
  static Future<bool?> show(
    BuildContext context, {
    required String front,
    required String back,
    String? frontSubtext,
    String? backSubtext,
    String category = 'vocabulary',
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddToFlashcardDialog(
        category: category,
        card: FlashcardCardDraft(
            front: front,
            back: back,
            frontSubtext: frontSubtext,
            backSubtext: backSubtext),
      ),
    );
  }

  @override
  State<AddToFlashcardDialog> createState() => _AddToFlashcardDialogState();
}

class _AddToFlashcardDialogState extends State<AddToFlashcardDialog> {
  final _newDeckTitle = TextEditingController();
  bool _creatingNew = false;
  String? _selectedDeckId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FlashcardProvider>().loadOutline();
    });
  }

  @override
  void dispose() {
    _newDeckTitle.dispose();
    super.dispose();
  }

  Future<void> _addTo(String deckId) => _finish(
      context.read<FlashcardProvider>().addCard(deckId, widget.card),
      'Đã thêm vào bộ flashcard!');

  Future<void> _addToNewDeck() async {
    final title = _newDeckTitle.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Vui lòng nhập tên bộ thẻ'),
        backgroundColor: AppColors.warningStrong,
      ));
      return;
    }
    await _finish(
      context.read<FlashcardProvider>().addCardToNewDeck(title, widget.card, category: widget.category),
      'Đã tạo bộ "$title" và thêm thẻ!',
    );
  }

  /// Xong thì đóng bảng; lỗi thì giữ bảng mở để người dùng thử lại.
  Future<void> _finish(Future<String?> write, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final error = await write;
    if (error == null) navigator.pop(true);
    messenger.showSnackBar(SnackBar(
      content: Text(error ?? done),
      backgroundColor:
          error == null ? AppColors.successStrong : AppColors.errorStrong,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FlashcardProvider>();
    final media = MediaQuery.of(context);
    // Bàn phím mở ra khi gõ tên bộ mới: đẩy bảng lên trên nó, không thì nút "Tạo
    // và thêm thẻ" bị che.
    final keyboard = media.viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: _sheet(context, provider, maxHeight: math.min(media.size.height * 0.7, media.size.height * 0.94 - keyboard)),
    );
  }

  Widget _sheet(BuildContext context, FlashcardProvider provider, {required double maxHeight}) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: context.colors.border, borderRadius: AppRadius.pillAll),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Row(
              children: [
                Icon(Icons.style_outlined, color: context.colors.primary),
                const SizedBox(width: AppSpacing.md),
                Text(
                  'Thêm vào bộ thẻ',
                  style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _CardPreview(card: widget.card),
          const Divider(height: AppSpacing.xl),
          Expanded(
            child: provider.isSaving
                ? const Center(child: CircularProgressIndicator())
                : _creatingNew
                    ? _NewDeckForm(
                        controller: _newDeckTitle,
                        hint: widget.category == 'kanji' ? 'Ví dụ: Kanji bài 28' : 'Ví dụ: Từ vựng N5 yêu thích',
                        onSubmit: _addToNewDeck)
                    : AsyncView<List<FlashcardDeck>>(
                        state: provider.outline,
                        onRetry: provider.loadOutline,
                        isEmpty: (decks) => decks.isEmpty,
                        emptyTitle: 'Chưa có bộ flashcard nào',
                        emptyIcon: Icons.folder_open,
                        emptyAction: TextButton(
                          onPressed: () => setState(() => _creatingNew = true),
                          child: const Text('Tạo bộ mới'),
                        ),
                        builder: (context, decks) => _DeckPicker(
                          nodes: arrangeDecks(decks),
                          selectedId: _selectedDeckId,
                          onSelect: (id) => setState(() => _selectedDeckId =
                              _selectedDeckId == id ? null : id),
                          onAdd: _addTo,
                        ),
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: AppSpacing.page,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Huỷ')),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          setState(() => _creatingNew = !_creatingNew),
                      icon: Icon(_creatingNew ? Icons.list : Icons.add),
                      label:
                          Text(_creatingNew ? 'Bộ có sẵn' : 'Tạo bộ mới'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.card});

  final FlashcardCardDraft card;

  @override
  Widget build(BuildContext context) {
    final subtext = card.frontSubtext;
    return Container(
      margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl, vertical: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surfaceVariant,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.front,
                    style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.bold)),
                if (subtext != null)
                  Text(subtext,
                      style: AppTypography.ui(size: AppTypography.bodySmall, color: context.colors.textSecondary)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward, color: context.colors.textDisabled),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(card.back,
                style: AppTypography.ui(size: AppTypography.body),
                textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

/// Mọi bộ kể cả bộ con, kèm đường dẫn. Chạm một bộ để chọn, rồi bấm "Thêm" trên chính bộ đó.
class _DeckPicker extends StatelessWidget {
  const _DeckPicker(
      {required this.nodes,
      required this.selectedId,
      required this.onSelect,
      required this.onAdd});

  final List<FlashcardDeckNode> nodes;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        for (final FlashcardDeckNode(:deck, :path) in nodes)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: CozyPanel(
              padding: EdgeInsets.zero,
              color: deck.id == selectedId ? context.colors.tint : null,
              borderColor:
                  deck.id == selectedId ? context.colors.primary : null,
              child: ListTile(
                leading: const IconSquare(Icons.style_outlined),
                title: Text(deck.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([if (path.isNotEmpty) path.join(' › '), '${deck.cardCount} thẻ'].join(' · ')),
                trailing: deck.id == selectedId
                    ? FilledButton(
                        onPressed: () => onAdd(deck.id),
                        child: const Text('Thêm'))
                    : const Icon(Icons.chevron_right),
                onTap: () => onSelect(deck.id),
              ),
            ),
          ),
      ],
    );
  }
}

class _NewDeckForm extends StatelessWidget {
  const _NewDeckForm({required this.controller, required this.hint, required this.onSubmit});

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tạo bộ flashcard mới',
              style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Tên bộ flashcard *',
              hintText: hint,
              prefixIcon: const Icon(Icons.title),
            ),
            autofocus: true,
            onSubmitted: (_) => onSubmit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
                onPressed: onSubmit,
                icon: const Icon(Icons.check),
                label: const Text('Tạo và thêm thẻ')),
          ),
        ],
      ),
    );
  }
}
