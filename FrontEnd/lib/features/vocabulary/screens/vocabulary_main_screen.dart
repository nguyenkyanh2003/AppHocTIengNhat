import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../../flashcards/providers/flashcard_provider.dart';
import '../../flashcards/widgets/add_to_flashcard_dialog.dart';
import '../../flashcards/widgets/flashcard_decks_tab.dart';
import '../models/vocabulary.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/vocabulary_provider.dart';
import '../providers/vocabulary_set_provider.dart';
import '../widgets/vocabulary_filter_bar.dart';
import '../widgets/vocabulary_list_view.dart';
import '../widgets/vocabulary_sets_tab.dart';

/// Màn từ vựng.
///
/// Tab đầu là các **bộ học** khoảng 20 từ — cách học chính. Danh sách đầy đủ
/// lùi về tab "Tra cứu" cho lúc cần tìm nhanh một từ.

class VocabularyMainScreen extends StatefulWidget {
  const VocabularyMainScreen({super.key});

  @override
  State<VocabularyMainScreen> createState() => _VocabularyMainScreenState();
}

class _VocabularyMainScreenState extends State<VocabularyMainScreen> with SingleTickerProviderStateMixin {
  static const _setsTab = 0;
  static const _lookupTab = 1;
  static const _decksTab = 2;

  late final TabController _tabController = TabController(length: 3, vsync: this)..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sets = context.read<VocabularySetProvider>()
        ..useDefaultLevel(context.read<AuthProvider>().user?.currentLevel);
      sets.loadSets();
      context.read<VocabularyProvider>().loadVocabularies(refresh: true);
      context.read<FlashcardProvider>().loadDecks();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Làm mới đúng tab đang mở, không nạp lại cả hai.
  Future<void> _refreshCurrentTab() => switch (_tabController.index) {
        _setsTab => context.read<VocabularySetProvider>().loadSets(),
        _lookupTab => context.read<VocabularyProvider>().loadVocabularies(refresh: true),
        _ => context.read<FlashcardProvider>().loadDecks(),
      };

  /// Tạo xong provider tự tải lại danh sách bộ thẻ.
  void _createDeck() => context.push('/flashcards/new');

  void _openDetail(Vocabulary vocabulary) {
    context.push('/vocabulary/${vocabulary.id}');
  }

  void _addToFlashcard(Vocabulary vocabulary) {
    AddToFlashcardDialog.show(
      context,
      front: vocabulary.word,
      back: vocabulary.meaning,
      frontSubtext: vocabulary.hiragana,
    );
  }

  Future<void> _play(Vocabulary vocabulary) => pronounce(
        context,
        audioUrl: vocabulary.audioUrl,
        text: vocabulary.hiragana.isNotEmpty ? vocabulary.hiragana : vocabulary.word,
      );

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Từ vựng',
      // Tab thuộc khung trang nên do `AppScaffold` dựng; vùng cuộn của mỗi
      // tab vẫn thuộc về chính tab đó.
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Bộ từ vựng'),
          Tab(text: 'Tra cứu'),
          Tab(text: 'Bộ thẻ của tôi'),
        ],
      ),
      onRefresh: _refreshCurrentTab,
      body: TabBarView(
        controller: _tabController,
        children: [
          const VocabularySetsTab(),
          _VocabularyListTab(
            onOpen: _openDetail,
            onAddToFlashcard: _addToFlashcard,
            onPlayAudio: _play,
          ),
          FlashcardDecksTab(onCreateDeck: _createDeck),
        ],
      ),
      floatingActionButton: _tabController.index == _decksTab
          ? FloatingActionButton.extended(
              onPressed: _createDeck,
              icon: const LineIcon(CozyIcon.plus, size: 20, strokeWidth: 2.2),
              label: const Text('Tạo bộ thẻ'),
            )
          : null,
    );
  }
}

class _VocabularyListTab extends StatelessWidget {
  const _VocabularyListTab({
    required this.onOpen,
    required this.onAddToFlashcard,
    required this.onPlayAudio,
  });

  final void Function(Vocabulary vocabulary) onOpen;
  final void Function(Vocabulary vocabulary) onAddToFlashcard;
  final Future<void> Function(Vocabulary vocabulary) onPlayAudio;

  @override
  Widget build(BuildContext context) {
    return Consumer<VocabularyProvider>(
      builder: (context, provider, _) {
        final items = provider.vocabularies;

        return Column(
          children: [
            // Bộ lọc và nút học dùng chung bề rộng với danh sách bên dưới,
            // nếu không thì trên màn rộng chúng chạy dài hơn hẳn các thẻ.
            ContentPane(
              padding: EdgeInsets.zero,
              child: VocabularyFilterBar(
                selectedLevel: provider.selectedLevel,
                onSearch: provider.searchVocabularies,
                onLevelChanged: provider.filterByLevel,
                onClear: provider.resetFilter,
              ),
            ),
            if (items.isNotEmpty)
              ContentPane(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: CozyPrimaryButton(
                    label: 'Học Flashcard (${items.length} từ)',
                    leadingIcon: CozyIcon.cards,
                    height: 48,
                    fontSize: AppTypography.body,
                    onPressed: () => context.push(
                      Uri(
                        path: '/vocabulary/study',
                        queryParameters: provider.selectedLevel == null ? null : {'level': provider.selectedLevel},
                      ).toString(),
                      extra: items,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: VocabularyListView(
                state: provider.listState,
                hasNextPage: provider.hasNextPage,
                isLoadingMore: provider.isLoadingMore,
                loadMoreError: provider.loadMoreError,
                onRefresh: () => provider.loadVocabularies(refresh: true),
                onLoadMore: provider.loadMore,
                onOpen: onOpen,
                onAddToFlashcard: onAddToFlashcard,
                onPlayAudio: onPlayAudio,
              ),
            ),
          ],
        );
      },
    );
  }
}
