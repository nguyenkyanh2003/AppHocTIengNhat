import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../../auth/providers/auth_provider.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/news.dart';
import '../providers/news_provider.dart';
import '../widgets/news_list_card.dart';

/// Danh sách bài đọc, mở sẵn ở cấp trong hồ sơ của người học.
class NewsListScreen extends StatefulWidget {
  const NewsListScreen({super.key});

  @override
  State<NewsListScreen> createState() => _NewsListScreenState();
}

class _NewsListScreenState extends State<NewsListScreen> {
  final _searchController = TextEditingController();
  String? _selectedLevel;

  /// Cấp trong hồ sơ khi danh sách đang hiện cấp khác vì cấp đó chưa có bài.
  String? _missingLevel;
  bool _showBookmarks = false;

  @override
  void initState() {
    super.initState();
    _selectedLevel = normalizeJlptLevel(Provider.of<AuthProvider?>(context, listen: false)?.user?.currentLevel);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadProfileLevel();
    });
  }

  /// Lần mở đầu: đúng cấp của người học, hoặc cấp gần nhất có bài.
  Future<void> _loadProfileLevel() async {
    final level = _selectedLevel;
    if (level == null) return _load();
    final shown = await context.read<NewsProvider>().loadForLevel(level);
    if (!mounted || _selectedLevel != level) return;
    setState(() {
      _selectedLevel = shown;
      _missingLevel = shown == level ? null : level;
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
    setState(() {
      _selectedLevel = level;
      _missingLevel = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NewsProvider>();
    // Tin yêu thích lọc trên danh sách đã tải, nên luôn có sẵn, không có nhánh tải hay lỗi.
    final state = _showBookmarks ? ViewState.data(provider.bookmarkedNews) : provider.listState;
    return AppScaffold(
      title: 'Tin tức',
      actions: [
        IconButton(
          tooltip: _showBookmarks ? 'Xem mọi bài' : 'Bài đã lưu',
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
                semanticLabel: 'Lọc theo trình độ',
                options: [(null, 'Tất cả'), for (final level in kJlptLevels) (level, level)],
                selected: _selectedLevel,
                onChanged: _selectLevel,
              ),
            ),
            if (_missingLevel case final missing? when !_showBookmarks)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
                child: Text(
                  'Chưa có bài $missing nên đang hiện bài $_selectedLevel, cấp gần trình độ của bạn nhất.',
                  style: AppTypography.ui(size: AppTypography.caption, color: context.colors.textSecondary, height: 1.4),
                ),
              ),
            Expanded(
              child: AsyncView<List<News>>(
                state: state,
                onRetry: _load,
                isEmpty: (items) => items.isEmpty,
                emptyTitle: _showBookmarks
                    ? 'Chưa lưu bài nào'
                    : _selectedLevel == null
                        ? 'Không có bài nào'
                        : 'Chưa có bài $_selectedLevel nào',
                emptyIcon: Icons.newspaper_outlined,
                emptyAction: _showBookmarks || _selectedLevel == null
                    ? null
                    : TextButton(onPressed: () => _selectLevel(null), child: const Text('Xem mọi cấp')),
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
