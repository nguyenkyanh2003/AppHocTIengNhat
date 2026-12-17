import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../achievements/models/achievement_labels.dart';
import '../models/admin_achievement.dart';
import '../providers/admin_achievements_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_achievement_card.dart';
import '../widgets/admin_achievement_dialogs.dart';
import '../widgets/admin_achievement_table.dart';
import '../widgets/admin_filters.dart';
import '../widgets/admin_stat_bar.dart';

/// Quản lý huy hiệu. [service] chỉ để test truyền service giả.
class AdminAchievementManagementScreen extends StatelessWidget {
  const AdminAchievementManagementScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminAchievementsProvider(service: service)..load(),
      child: const _AchievementsView(),
    );
  }
}

class _AchievementsView extends StatefulWidget {
  const _AchievementsView();

  @override
  State<_AchievementsView> createState() => _AchievementsViewState();
}

class _AchievementsViewState extends State<_AchievementsView> {
  /// `null` là tất cả độ hiếm.
  String? _selectedRarity;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminAchievementsProvider>();
    final all = provider.achievements.valueOrNull ?? const <AdminAchievement>[];

    return AppScaffold(
      title: 'Quản lý thành tích',
      actions: [
        IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: provider.load),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            AdminStatBar(stats: [
              (label: 'Tổng', value: '${all.length}', color: null),
              (label: 'Lượt mở khoá', value: '${all.fold<int>(0, (sum, a) => sum + a.unlocked)}', color: AppColors.primary),
              (label: 'Đang ẩn', value: '${all.where((a) => !a.definition.isActive).length}', color: AppColors.neutral),
            ]),
            AppGap.sm,
            AdminFilterChips<String?>(
              options: [
                (null, 'Tất cả'),
                for (final MapEntry(:key, :value) in achievementRarityLabels.entries) (key, value),
              ],
              selected: _selectedRarity,
              onSelected: (rarity) => setState(() => _selectedRarity = rarity),
            ),
            Expanded(
              child: AsyncView<List<AdminAchievement>>(
                state: provider.achievements.map(_visible),
                onRetry: provider.load,
                isEmpty: (items) => items.isEmpty,
                emptyTitle: 'Không có thành tích nào',
                emptyIcon: Icons.emoji_events_outlined,
                builder: (context, items) => AdaptiveTable<AdminAchievement>(
                  // Chừa chỗ để nút thêm không che dòng cuối.
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxl * 3),
                  items: items,
                  onRefresh: provider.load,
                  rowKey: (a) => ValueKey(a.definition.id),
                  columns: adminAchievementColumns(),
                  cardBuilder: (context, achievement) => AdminAchievementCard(achievement: achievement),
                  onRowTap: (achievement) => showAchievementFormDialog(context, initial: achievement.definition),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAchievementFormDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm thành tích'),
      ),
    );
  }

  List<AdminAchievement> _visible(List<AdminAchievement> items) => _selectedRarity == null
      ? items
      : [for (final item in items) if (item.definition.rarity == _selectedRarity) item];
}
