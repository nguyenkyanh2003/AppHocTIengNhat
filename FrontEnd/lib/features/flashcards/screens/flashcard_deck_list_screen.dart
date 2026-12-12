import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/line_icon.dart';
import '../providers/flashcard_provider.dart';
import '../widgets/flashcard_decks_tab.dart';

/// Danh sách bộ thẻ của người dùng, mở từ ô "Bộ thẻ" ở trang Ôn tập.
class FlashcardDeckListScreen extends StatefulWidget {
  const FlashcardDeckListScreen({super.key});

  @override
  State<FlashcardDeckListScreen> createState() => _FlashcardDeckListScreenState();
}

class _FlashcardDeckListScreenState extends State<FlashcardDeckListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FlashcardProvider>().loadDecks();
    });
  }

  /// Tạo xong provider tự tải lại danh sách, nên không cần chờ form đóng.
  void _createDeck() => context.push('/flashcards/new');

  @override
  Widget build(BuildContext context) {
    // Chưa có bộ nào thì nút "Tạo bộ thẻ đầu tiên" nằm giữa màn rỗng; nút nổi
    // trùng việc với nó nên ẩn (khuôn màn rỗng ở `AsyncView.emptyAction`).
    final empty = context.watch<FlashcardProvider>().decks.valueOrNull?.isEmpty ?? false;
    return AppScaffold(
      title: 'Bộ thẻ của tôi',
      body: ContentWidthLimit(child: FlashcardDecksTab(onCreateDeck: _createDeck)),
      floatingActionButton: empty
          ? null
          : FloatingActionButton.extended(
              onPressed: _createDeck,
              icon: const LineIcon(CozyIcon.plus, size: 20, strokeWidth: 2.2),
              label: const Text('Tạo bộ thẻ'),
            ),
    );
  }
}
