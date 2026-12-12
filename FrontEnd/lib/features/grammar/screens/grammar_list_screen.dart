import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/grammar.dart';
import '../providers/grammar_provider.dart';
import '../widgets/grammar_card.dart';

/// Ngữ pháp của một cấp, theo thứ tự người học gặp mẫu trong giáo trình; có
/// từ khoá thì tìm trên mọi cấp.
class GrammarListScreen extends StatefulWidget {
  const GrammarListScreen({super.key, this.level});

  final String? level;

  @override
  State<GrammarListScreen> createState() => _GrammarListScreenState();
}

class _GrammarListScreenState extends State<GrammarListScreen> {
  static const _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  final _searchController = TextEditingController();
  late String _level = widget.level ?? 'N5';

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

  /// Có từ khoá thì tìm trên mọi cấp độ, không thì liệt kê cấp độ đang chọn.
  Future<void> _load() {
    final search = _searchController.text.trim();
    return context.read<GrammarProvider>().load(
          level: search.isEmpty ? _level : null,
          search: search.isEmpty ? null : search,
          sort: search.isEmpty ? GrammarSort.course : GrammarSort.title,
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GrammarProvider>();
    return AppScaffold(
      title: 'Ngữ pháp',
      body: ContentWidthLimit(
        child: Column(
          children: [
            Padding(
              padding: AppSpacing.page,
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm ngữ pháp...',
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
                    onChanged: (_) {
                      setState(() {});
                      _load();
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CozySegmentTabs<String>(
                    expand: true,
                    semanticLabel: 'Chọn trình độ',
                    options: [for (final level in _levels) (level, level)],
                    selected: _level,
                    onChanged: (level) {
                      setState(() => _level = level);
                      _load();
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: CozyOutlineButton(
                      label: 'Luyện điền mẫu $_level',
                      leadingIcon: CozyIcon.pencil,
                      height: 44,
                      fontSize: AppTypography.bodySmall,
                      onPressed: () => context.push('/grammar/practice?level=$_level'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AsyncView<List<Grammar>>(
                state: provider.listState,
                onRetry: _load,
                isEmpty: (grammars) => grammars.isEmpty,
                emptyTitle: 'Không tìm thấy ngữ pháp',
                builder: (context, grammars) => PagedListView<Grammar>(
                  items: grammars,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xl),
                  hasMore: provider.hasMore,
                  isLoadingMore: provider.isLoadingMore,
                  loadMoreError: provider.loadMoreError,
                  onLoadMore: provider.loadMore,
                  // Đang xem một cấp thì nhãn cấp trên từng thẻ chỉ lặp lại hàng
                  // chọn cấp; tìm trên mọi cấp thì nhãn mới có ích.
                  itemBuilder: (context, grammar) => GrammarCard(
                    grammar: grammar,
                    showLevel: _searchController.text.trim().isNotEmpty,
                    onTap: () => context.push('/grammar/${grammar.id}'),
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
