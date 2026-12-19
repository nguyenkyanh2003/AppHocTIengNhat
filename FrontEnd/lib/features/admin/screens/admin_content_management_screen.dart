import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/network/api_envelope.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/search_field.dart';
import '../providers/admin_content_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_content_actions.dart';
import '../widgets/admin_content_card.dart';
import '../widgets/admin_content_editor.dart';
import '../widgets/admin_content_table.dart';
import '../widgets/admin_content_type_selector.dart';
import '../widgets/admin_filters.dart';

/// Quản lý từ vựng, Kanji, ngữ pháp và bài học. [service] chỉ để test truyền
/// service giả.
class AdminContentManagementScreen extends StatelessWidget {
  const AdminContentManagementScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminContentProvider(service: service)..load(),
      child: const _ContentView(),
    );
  }
}

class _ContentView extends StatelessWidget {
  const _ContentView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminContentProvider>();
    final type = provider.type;
    final name = type.label.toLowerCase();

    void onAction(AdminContentAction action, JsonObject item) => switch (action) {
          AdminContentAction.edit => showAdminContentEditor(context, item: item),
          AdminContentAction.duplicate => showAdminContentEditor(context, item: item, duplicate: true),
          AdminContentAction.delete => confirmDeleteAdminContent(context, item),
        };

    return AppScaffold(
      title: 'Quản lý nội dung',
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: provider.load, tooltip: 'Làm mới'),
        IconButton(
          icon: const Icon(Icons.upload_file),
          onPressed: provider.isBusy ? null : () => showAdminContentImportDialog(context),
          tooltip: 'Import dữ liệu',
        ),
        IconButton(
          icon: const Icon(Icons.download),
          onPressed: provider.isBusy ? null : () => exportAdminContent(context),
          tooltip: 'Xuất CSV',
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            AdminContentTypeSelector(selected: type, onSelect: provider.selectType),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
              child: SearchField(key: ValueKey(type), hint: 'Tìm $name…', onSearch: provider.searchContent),
            ),
            AdminLevelFilter(selected: provider.level, onSelected: provider.selectLevel),
            if (provider.isBusy || provider.isRefreshing) const LinearProgressIndicator(minHeight: 2),
            if (provider.items.hasData) AdminCountLine(shown: provider.items.valueOrNull!.length, total: provider.total),
            Expanded(
              child: AsyncView<List<JsonObject>>(
                state: provider.items,
                onRetry: provider.load,
                isEmpty: (items) => items.isEmpty,
                emptyTitle: 'Không có $name',
                builder: (context, items) => AdaptiveTable<JsonObject>(
                  // Chừa chỗ để nút thêm không che dòng cuối.
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxl * 3),
                  items: items,
                  onRefresh: provider.load,
                  rowKey: (item) => ValueKey(item['_id']),
                  columns: adminContentColumns(type, onAction: onAction),
                  cardBuilder: (context, item) => AdminContentCard(item: item, type: type, onAction: onAction),
                  onRowTap: (item) => onAction(AdminContentAction.edit, item),
                  paging: TablePaging(
                    hasMore: provider.hasMore,
                    isLoadingMore: provider.isLoadingMore,
                    error: provider.loadMoreError,
                    onLoadMore: provider.loadMore,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAdminContentEditor(context),
        icon: const Icon(Icons.add),
        label: Text('Thêm $name'),
      ),
    );
  }
}
