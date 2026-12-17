import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/vnd.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/admin_transaction.dart';
import '../providers/admin_transactions_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_filters.dart';
import '../widgets/admin_stat_bar.dart';
import '../widgets/admin_transaction_actions.dart';
import '../widgets/admin_transaction_card.dart';
import '../widgets/admin_transaction_table.dart';

/// Duyệt giao dịch và xem lịch sử thanh toán. [service] chỉ để test truyền
/// service giả.
class AdminTransactionScreen extends StatelessWidget {
  const AdminTransactionScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminTransactionsProvider(service: service)..load(),
      child: const _TransactionsView(),
    );
  }
}

class _TransactionsView extends StatelessWidget {
  const _TransactionsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminTransactionsProvider>();

    // Phần tổng quan và bộ lọc không cuộn cùng danh sách: khi danh sách
    // chuyển sang dạng bảng, header cột phải dính lại chứ không trôi theo.
    return AppScaffold(
      title: 'Quản lý giao dịch',
      actions: [
        IconButton(icon: const Icon(Icons.refresh), tooltip: 'Tải lại', onPressed: provider.load),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            AsyncView<AdminTransactionStats>(
              state: provider.stats,
              compact: true,
              builder: (context, stats) => AdminStatBar(stats: [
                (label: 'Tổng', value: '${stats.total}', color: null),
                (label: 'Chờ duyệt', value: '${stats.open}', color: AppColors.warning),
                (label: 'Đã thu', value: formatVnd(stats.revenue), color: AppColors.success),
              ]),
            ),
            AppGap.sm,
            AdminFilterChips<String?>(
              options: [
                (null, 'Tất cả'),
                for (final MapEntry(:key, :value) in AdminTransactionsProvider.statuses.entries) (key, value),
              ],
              selected: provider.status,
              onSelected: provider.selectStatus,
            ),
            if (provider.isRefreshing) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: AsyncView<List<AdminTransaction>>(
                state: provider.transactions,
                onRetry: provider.load,
                isEmpty: (items) => items.isEmpty,
                emptyTitle: 'Chưa có giao dịch nào',
                emptyIcon: Icons.receipt_long_outlined,
                builder: (context, items) => AdaptiveTable<AdminTransaction>(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  items: items,
                  onRefresh: provider.load,
                  rowKey: (tx) => ValueKey(tx.id),
                  columns: adminTransactionColumns(),
                  cardBuilder: (context, tx) => AdminTransactionCard(transaction: tx),
                  onRowTap: (tx) => showAdminTransactionDetails(context, tx),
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
    );
  }
}
