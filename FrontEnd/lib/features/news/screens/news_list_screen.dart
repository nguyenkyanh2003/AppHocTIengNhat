import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/news.dart';
import '../providers/news_provider.dart';
import '../widgets/news_list_card.dart';

class NewsListScreen extends StatefulWidget {
  const NewsListScreen({super.key});

  @override
  State<NewsListScreen> createState() => _NewsListScreenState();
}

class _NewsListScreenState extends State<NewsListScreen> {
  static const _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  final _searchController = TextEditingController();
  String? _selectedLevel;
  bool _showBookmarks = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() {
    final search = _searchController.text.trim();
    return context.read<NewsProvider>().load(level: _selectedLevel, search: search.isEmpty ? null : search);
  }

  void _selectLevel(String? level) {
    setState(() => _selectedLevel = level);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NewsProvider>();
    // Tin yêu thích lọc trên danh sách đã tải, nên luôn có sẵn, không có nhánh tải hay lỗi.
    final state = _showBookmarks ? ViewState.data(provider.bookmarkedNews) : provider.listState;
    return AppScaffold(
      title: 'Tin Tức',
      actions: [
        IconButton(
          tooltip: _showBookmarks ? 'Xem mọi tin' : 'Tin đã lưu',
          icon: Icon(_showBookmarks ? Icons.bookmark : Icons.bookmark_border),
          onPressed: () => setState(() => _showBookmarks = !_showBookmarks),
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
              child: TextField(
                controller: _searchController,
                onChanged: (_) {
                  setState(() {});
                  _load();
                },
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm tin tức...',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: LineIcon(CozyIcon.search, size: 20),
                  ),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Xoá tìm kiếm',
                          icon: const LineIcon(CozyIcon.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                            _load();
                          },
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
              child: CozySegmentTabs<String?>(
                expand: true,
                semanticLabel: 'Lọc theo cấp độ',
                options: [(null, 'Tất cả'), for (final level in _levels) (level, level)],
                selected: _selectedLevel,
                onChanged: _selectLevel,
              ),
            ),
            Expanded(
              child: AsyncView<List<News>>(
                state: state,
                onRetry: _load,
                isEmpty: (items) => items.isEmpty,
                emptyTitle: _showBookmarks ? 'Chưa có tin tức yêu thích' : 'Không có tin tức nào',
                emptyIcon: Icons.newspaper,
                builder: (context, items) => RefreshIndicator(
                  onRefresh: provider.refresh,
                  // Tin đã lưu lọc trên danh sách đang có, nên không có trang sau.
                  child: PagedListView<News>(
                    items: items,
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xl),
                    hasMore: !_showBookmarks && provider.hasMore,
                    isLoadingMore: !_showBookmarks && provider.isLoadingMore,
                    loadMoreError: _showBookmarks ? null : provider.loadMoreError,
                    onLoadMore: provider.loadMore,
                    loadMoreExtent: 500,
                    itemBuilder: (context, news) => NewsListCard(news: news, provider: provider),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
