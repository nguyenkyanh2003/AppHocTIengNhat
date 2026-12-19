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
import '../../../shared/widgets/search_field.dart';
import '../models/grammar.dart';
import '../providers/grammar_provider.dart';
import '../widgets/grammar_card.dart';

/// Ngữ pháp theo thứ tự người học gặp mẫu trong giáo trình. Cấp độ và từ khoá
/// lọc cùng lúc; tìm trong một cấp mà không có thì mời tìm ở mọi cấp.
class GrammarListScreen extends StatefulWidget {
  const GrammarListScreen({super.key, this.level});

  final String? level;

  @override
  State<GrammarListScreen> createState() => _GrammarListScreenState();
}

class _GrammarListScreenState extends State<GrammarListScreen> {
  static const _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  String _search = '';

  /// `null` là mọi cấp.
  late String? _level = widget.level ?? 'N5';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => context.read<GrammarProvider>().load(
        level: _level,
        search: _search.isEmpty ? null : _search,
        sort: _search.isEmpty ? GrammarSort.course : GrammarSort.title,
      );

  void _selectLevel(String? level) {
    setState(() => _level = level);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GrammarProvider>();
    final level = _level;
    // Cấp chưa có mẫu nào thì cũng không có gì để luyện điền.
    final nothingToPractice = _search.isEmpty && (provider.listState.valueOrNull?.isEmpty ?? false);
    return AppScaffold(
      title: 'Ngữ pháp',
      body: ContentWidthLimit(
        child: Column(
          children: [
            Padding(
              padding: AppSpacing.page,
              child: Column(
                children: [
                  SearchField(
                    hint: 'Tìm kiếm ngữ pháp...',
                    onSearch: (keyword) {
                      _search = keyword;
                      _load();
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CozySegmentTabs<String?>(
                    expand: true,
                    semanticLabel: 'Chọn trình độ',
                    options: [(null, 'Tất cả'), for (final level in _levels) (level, level)],
                    selected: level,
                    onChanged: _selectLevel,
                  ),
                  if (level != null && !nothingToPractice) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: CozyOutlineButton(
                        label: 'Luyện điền mẫu $level',
                        leadingIcon: CozyIcon.pencil,
                        height: 44,
                        fontSize: AppTypography.bodySmall,
                        onPressed: () => context.push('/grammar/practice?level=$level'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: AsyncView<List<Grammar>>(
                state: provider.listState,
                onRetry: _load,
                isEmpty: (grammars) => grammars.isEmpty,
                emptyTitle: switch (level) {
                  null => 'Không tìm thấy ngữ pháp',
                  _ when _search.isEmpty => 'Chưa có ngữ pháp $level',
                  _ => 'Không có mẫu $level nào khớp "$_search"',
                },
                emptyAction: level == null
                    ? null
                    : TextButton(
                        onPressed: () => _selectLevel(null),
                        child: Text(_search.isEmpty ? 'Xem mọi cấp' : 'Tìm ở mọi cấp'),
                      ),
                builder: (context, grammars) => PagedListView<Grammar>(
                  items: grammars,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xl),
                  hasMore: provider.hasMore,
                  isLoadingMore: provider.isLoadingMore,
                  loadMoreError: provider.loadMoreError,
                  onLoadMore: provider.loadMore,
                  // Đang xem một cấp thì nhãn cấp trên từng thẻ chỉ lặp lại hàng
                  // chọn cấp; xem mọi cấp thì nhãn mới có ích.
                  itemBuilder: (context, grammar) => GrammarCard(
                    grammar: grammar,
                    showLevel: level == null,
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
