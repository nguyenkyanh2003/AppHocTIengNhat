import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/search_field.dart';
import '../models/admin_user.dart';
import '../providers/admin_users_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_filters.dart';
import '../widgets/admin_stat_bar.dart';
import '../widgets/admin_user_actions.dart';
import '../widgets/admin_user_card.dart';
import '../widgets/admin_user_table.dart';
import '../widgets/send_notification_dialog.dart';

/// Quản lý tài khoản: tìm và lọc phía server, tải thêm khi cuộn.
/// [service] chỉ để test truyền service giả.
class AdminUserManagementScreen extends StatelessWidget {
  const AdminUserManagementScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminUsersProvider(service: service)..load(),
      child: const _UsersView(),
    );
  }
}

class _UsersView extends StatelessWidget {
  const _UsersView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminUsersProvider>();

    return AppScaffold(
      title: 'Quản lý người dùng',
      actions: [
        IconButton(
          tooltip: 'Gửi thông báo cho tất cả',
          icon: const Icon(Icons.campaign_outlined),
          onPressed: () => openSendNotificationForm(context),
        ),
        IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: provider.load),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            AsyncView<AdminUserStats>(
              state: provider.stats,
              compact: true,
              builder: (context, stats) => AdminStatBar(stats: [
                (label: 'Tài khoản', value: '${stats.total}', color: null),
                (label: 'Hoạt động', value: '${stats.active}', color: AppColors.success),
                (label: 'Quản trị', value: '${stats.admins}', color: AppColors.primary),
                (label: 'Bị khoá', value: '${stats.banned}', color: AppColors.error),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
              child: SearchField(hint: 'Tìm theo tên, tên đăng nhập hoặc email…', onSearch: provider.searchUsers),
            ),
            AdminFilterChips<AdminUserFilter>(
              options: [for (final filter in AdminUserFilter.values) (filter, filter.label)],
              selected: provider.filter,
              onSelected: provider.selectFilter,
            ),
            if (provider.isRefreshing) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: AsyncView<List<AdminUser>>(
                state: provider.users,
                onRetry: provider.load,
                isEmpty: (users) => users.isEmpty,
                emptyTitle: 'Không có người dùng nào',
                emptyIcon: Icons.people_outline,
                builder: (context, users) => AdaptiveTable<AdminUser>(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  items: users,
                  onRefresh: provider.load,
                  rowKey: (user) => ValueKey(user.id),
                  columns: adminUserColumns(),
                  cardBuilder: (context, user) => AdminUserCard(user: user),
                  onRowTap: (user) => showAdminUserDetails(context, user),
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
