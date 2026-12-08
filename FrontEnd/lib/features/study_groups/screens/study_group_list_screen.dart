import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/study_group.dart';
import '../providers/study_group_provider.dart';
import '../widgets/study_group_card.dart';
import '../widgets/study_group_dialogs.dart';

class StudyGroupListScreen extends StatefulWidget {
  const StudyGroupListScreen({super.key});

  @override
  State<StudyGroupListScreen> createState() => _StudyGroupListScreenState();
}

class _StudyGroupListScreenState extends State<StudyGroupListScreen> with SingleTickerProviderStateMixin {
  late final _tabController = TabController(length: 2, vsync: this);
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<StudyGroupProvider>();
      provider.loadMyGroups();
      provider.loadAllGroups();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _search(String query) {
    context.read<StudyGroupProvider>().setSearchQuery(query);
    _tabController.animateTo(1);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyGroupProvider>();
    return AppScaffold(
      title: 'Nhóm học',
      actions: [
        IconButton(
          tooltip: 'Tìm nhóm',
          icon: LineIcon(CozyIcon.search, size: 22),
          onPressed: () =>
              showStudyGroupSearchDialog(context, searchController: _searchController, performSearch: _search),
        ),
        IconButton(
          tooltip: 'Lọc theo cấp độ',
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => showStudyGroupFilterDialog(context, tabController: _tabController),
        ),
      ],
      bottom: _GroupTabs(controller: _tabController),
      body: ContentWidthLimit(
        child: TabBarView(
          controller: _tabController,
          children: [
            AsyncView<List<StudyGroup>>(
              state: provider.myGroups,
              onRetry: provider.loadMyGroups,
              isEmpty: (groups) => groups.isEmpty,
              emptyTitle: 'Bạn chưa tham gia nhóm nào',
              emptyIcon: Icons.group_off,
              emptyAction: CozyPrimaryButton(
                label: 'Khám phá nhóm',
                height: 48,
                fontSize: AppTypography.body,
                trailingIcon: CozyIcon.arrowRight,
                onPressed: () => _tabController.animateTo(1),
              ),
              builder: (context, groups) => RefreshIndicator(
                onRefresh: provider.loadMyGroups,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
                  itemCount: groups.length,
                  itemBuilder: (context, index) => StudyGroupCard(group: groups[index], isMyGroup: true),
                ),
              ),
            ),
            AsyncView<List<StudyGroup>>(
              state: provider.allGroups,
              onRetry: provider.loadAllGroups,
              isEmpty: (groups) => groups.isEmpty,
              emptyTitle: provider.searchQuery != null ? 'Không tìm thấy nhóm phù hợp' : 'Chưa có nhóm nào',
              emptyIcon: Icons.search_off,
              builder: (context, groups) => RefreshIndicator(
                onRefresh: provider.loadAllGroups,
                child: PagedListView<StudyGroup>(
                  items: groups,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
                  hasMore: provider.hasMore,
                  isLoadingMore: provider.isLoadingMore,
                  loadMoreError: provider.loadMoreError,
                  onLoadMore: provider.loadMore,
                  itemBuilder: (context, group) => StudyGroupCard(group: group, isMyGroup: false),
                ),
              ),
            ),
          ],
        ),
      ),
      // Tạo xong provider tự tải lại "Nhóm của tôi".
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/study-groups/new'),
        icon: const LineIcon(CozyIcon.plus, size: 22),
        label: const Text('Tạo nhóm'),
      ),
    );
  }
}

class _GroupTabs extends StatelessWidget implements PreferredSizeWidget {
  const _GroupTabs({required this.controller});

  final TabController controller;

  @override
  Size get preferredSize => const Size.fromHeight(kTextTabBarHeight);

  /// Kiểu tab chung của app (chữ mực, gạch sage) — như mọi màn có tab khác.
  @override
  Widget build(BuildContext context) {
    return TabBar(
      controller: controller,
      tabs: const [Tab(text: 'Nhóm của tôi'), Tab(text: 'Khám phá')],
    );
  }
}
