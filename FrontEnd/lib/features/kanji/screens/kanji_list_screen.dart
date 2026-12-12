import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/kanji.dart';
import '../models/kanji_radical.dart';
import '../providers/kanji_provider.dart';
import '../widgets/kanji_list_card.dart';
import '../widgets/kanji_radical_grid.dart';

/// Kho Kanji: mở ra là danh sách chữ của cấp đang chọn; chế độ "Theo bộ thủ" là
/// lưới bộ (bộ nhiều chữ trước) → các chữ cùng bộ kèm mẹo nhớ. Ô tìm kiếm tìm
/// thẳng chữ trong cấp đang chọn.
class KanjiListScreen extends StatefulWidget {
  const KanjiListScreen({super.key});

  @override
  State<KanjiListScreen> createState() => _KanjiListScreenState();
}

class _KanjiListScreenState extends State<KanjiListScreen> {
  static const _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<KanjiProvider>().loadKanjis();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiProvider>();
    return AppScaffold(
      title: 'Kanji',
      actions: [
        IconButton(
          tooltip: 'Tìm bằng viết tay',
          icon: const LineIcon(CozyIcon.brush, size: 22),
          onPressed: () => context.push('/kanji/handwriting?level=${provider.selectedLevel ?? 'N5'}'),
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            _searchBar(provider),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
              child: CozySegmentTabs<String?>(
                expand: true,
                semanticLabel: 'Trình độ',
                options: [(null, 'Tất cả'), for (final level in _levels) (level, level)],
                selected: provider.selectedLevel,
                onChanged: provider.filterByLevel,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
              child: CozySegmentTabs<bool>(
                expand: true,
                semanticLabel: 'Cách xem',
                options: const [(false, 'Danh sách chữ'), (true, 'Theo bộ thủ')],
                selected: provider.byRadical,
                onChanged: provider.setByRadical,
              ),
            ),
            if (provider.showsRadicalGrid)
              Expanded(
                child: AsyncView<List<KanjiRadical>>(
                  state: provider.radicals,
                  onRetry: provider.loadRadicals,
                  isEmpty: (radicals) => radicals.isEmpty,
                  emptyTitle: 'Chưa có dữ liệu bộ thủ cho cấp này',
                  emptyIcon: Icons.grid_off_rounded,
                  builder: (context, radicals) => KanjiRadicalGrid(radicals: radicals),
                ),
              )
            else ...[
              if (provider.selectedRadical case final radical?) KanjiRadicalHeader(radical: radical),
              Expanded(
                child: AsyncView<List<Kanji>>(
                  state: provider.kanjis,
                  onRetry: provider.loadKanjis,
                  isEmpty: (kanjis) => kanjis.isEmpty,
                  emptyTitle: 'Không tìm thấy Kanji nào',
                  emptyIcon: Icons.search_off,
                  builder: (context, kanjis) => PagedListView<Kanji>(
                    items: kanjis,
                    padding: AppSpacing.page,
                    hasMore: provider.hasMore,
                    isLoadingMore: provider.isLoadingMore,
                    loadMoreError: provider.loadMoreError,
                    onLoadMore: provider.loadMore,
                    itemBuilder: (context, kanji) => KanjiListCard(kanji: kanji),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Tìm khi bấm Enter (không tìm theo từng phím gõ); xoá ô là về danh sách.
  Widget _searchBar(KanjiProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Tìm kiếm Kanji...',
          prefixIcon: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: LineIcon(CozyIcon.search, size: 22, color: context.colors.textSecondary),
          ),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Xoá từ khoá',
                  icon: const LineIcon(CozyIcon.close, size: 20),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                    provider.search('');
                  },
                ),
        ),
        onChanged: (value) {
          setState(() {});
          if (value.isEmpty && provider.searchQuery.isNotEmpty) provider.search('');
        },
        onSubmitted: provider.search,
      ),
    );
  }
}
