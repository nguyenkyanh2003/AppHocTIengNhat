import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/search_field.dart';
import '../models/admin_exercise.dart';
import '../providers/admin_exercises_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_exercise_actions.dart';
import '../widgets/admin_exercise_card.dart';
import '../widgets/admin_exercise_table.dart';
import '../widgets/admin_filters.dart';

/// Quản lý bài tập: tìm và lọc phía server, ẩn/hiện, xoá; soạn câu hỏi ở trang
/// riêng. [service] chỉ để test truyền service giả.
class AdminExerciseListScreen extends StatelessWidget {
  const AdminExerciseListScreen({super.key, this.service});

  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminExercisesProvider(service: service)..load(),
      child: const _ExercisesView(),
    );
  }
}

class _ExercisesView extends StatelessWidget {
  const _ExercisesView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminExercisesProvider>();

    return AppScaffold(
      title: 'Quản lý bài tập',
      actions: [
        IconButton(tooltip: 'Tải lại', icon: const Icon(Icons.refresh), onPressed: provider.load),
        AdminTypeFilterButton(
          options: {for (final type in exerciseTypes) type: type},
          selected: provider.type,
          onSelected: provider.selectType,
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
              child: SearchField(hint: 'Tìm theo tên bài tập…', onSearch: provider.searchExercises),
            ),
            AdminLevelFilter(selected: provider.level, onSelected: provider.selectLevel),
            AdminFilterChips<AdminExerciseFilter>(
              options: [for (final filter in AdminExerciseFilter.values) (filter, filter.label)],
              selected: provider.filter,
              onSelected: provider.selectFilter,
            ),
            if (provider.isRefreshing) const LinearProgressIndicator(minHeight: 2),
            if (provider.exercises.valueOrNull case final shown?)
              AdminCountLine(shown: shown.length, total: provider.total),
            Expanded(
              child: AsyncView<List<AdminExercise>>(
                state: provider.exercises,
                onRetry: provider.load,
                isEmpty: (exercises) => exercises.isEmpty,
                emptyTitle: 'Không có bài tập nào',
                emptyIcon: Icons.quiz_outlined,
                builder: (context, exercises) => AdaptiveTable<AdminExercise>(
                  // Chừa chỗ để nút thêm không che dòng cuối.
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxl * 3),
                  items: exercises,
                  onRefresh: provider.load,
                  rowKey: (exercise) => ValueKey(exercise.id),
                  columns: adminExerciseColumns(),
                  cardBuilder: (context, exercise) => AdminExerciseCard(exercise: exercise),
                  onRowTap: (exercise) => openAdminExerciseEditor(context, exercise: exercise),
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
        onPressed: () => openAdminExerciseEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm bài tập'),
      ),
    );
  }
}
