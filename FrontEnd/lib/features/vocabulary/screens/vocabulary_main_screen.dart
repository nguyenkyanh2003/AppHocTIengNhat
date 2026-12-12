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
import '../../flashcards/widgets/add_to_flashcard_dialog.dart';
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
///
/// Bộ thẻ tự tạo không còn là tab ở đây: nó là việc ôn, và đã có chỗ ở hub Ôn
/// tập (`/flashcards`). Một thứ ở hai nơi thì người học không biết đâu là chỗ
/// chính.

class VocabularyMainScreen extends StatefulWidget {
  const VocabularyMainScreen({super.key});

  @override
  State<VocabularyMainScreen> createState() => _VocabularyMainScreenState();
}

class _VocabularyMainScreenState extends State<VocabularyMainScreen> with SingleTickerProviderStateMixin {
  static const _setsTab = 0;

  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sets = context.read<VocabularySetProvider>()
        ..useDefaultLevel(context.read<AuthProvider>().user?.currentLevel);
      sets.loadSets();
      context.read<VocabularyProvider>().loadVocabularies(refresh: true);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Làm mới đúng tab đang mở, không nạp lại cả hai.
  Future<void> _refreshCurrentTab() => _tabController.index == _setsTab
      ? context.read<VocabularySetProvider>().loadSets()
      : context.read<VocabularyProvider>().loadVocabularies(refresh: true);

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
        ],
      ),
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
                    label: 'Học bằng flashcard (${items.length} từ)',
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
