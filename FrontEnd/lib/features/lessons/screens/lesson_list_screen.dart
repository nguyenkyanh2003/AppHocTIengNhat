import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/lesson_level.dart';
import '../providers/lesson_provider.dart';
import '../widgets/lesson_card.dart';
import '../widgets/lesson_level_bar.dart';
import '../widgets/lesson_situation_bar.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../../../shared/widgets/search_field.dart';
import '../models/lesson.dart';

/// Danh sách bài học, lọc theo trình độ JLPT rồi theo chủ đề.
class LessonListScreen extends StatefulWidget {
  const LessonListScreen({super.key});

  @override
  State<LessonListScreen> createState() => _LessonListScreenState();
}

class _LessonListScreenState extends State<LessonListScreen> {
  @override
  void initState() {
    super.initState();
    final lessons = context.read<LessonProvider>();

    // Nạp dữ liệu sẽ notifyListeners, nên phải đợi frame đầu dựng xong.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      lessons.openLessonList(
        defaultLevel: defaultLessonLevel(user?.currentLevel),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LessonProvider>();
    final userLevel =
        normalizeJlptLevel(context.watch<AuthProvider>().user?.currentLevel);

    return AppScaffold(
      title: 'Bài học',
      body: ContentWidthLimit(
        child: Column(
          children: [
            _buildSearchField(provider),
            // Trình độ đứng trên chủ đề vì dải chủ đề đổi theo trình độ.
            LessonLevelBar(
              selectedLevel: provider.selectedLevel,
              userLevel: userLevel,
              onChanged: provider.filterByLevel,
            ),
            LessonSituationBar(
              situations: provider.situations,
              selectedSituation: provider.selectedSituation,
              onChanged: provider.filterBySituation,
            ),
            // Giữ sẵn chỗ của thanh tải để danh sách không giật khi nó hiện ra.
            SizedBox(
              height: AppSpacing.xs,
              child: provider.isRefreshing ? const LinearProgressIndicator() : null,
            ),
            Expanded(child: _buildList(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(LessonProvider provider) => Padding(
        padding: AppSpacing.page,
        child: SearchField(
          hint: 'Tìm kiếm bài học...',
          initial: provider.searchQuery ?? '',
          onSearch: provider.searchLessons,
        ),
      );

  Widget _buildList(LessonProvider provider) {
    return AsyncView<List<Lesson>>(
      state: provider.lessons,
      onRetry: provider.loadLessons,
      isEmpty: (lessons) => lessons.isEmpty,
      emptyTitle: _emptyMessage(provider),
      emptyIcon: Icons.book_outlined,
      emptyAction: provider.selectedLevel == null
          ? null
          : TextButton(
              onPressed: () => provider.filterByLevel(null),
              child: const Text('Xem mọi trình độ'),
            ),
      builder: (context, lessons) => RefreshIndicator(
        onRefresh: provider.loadLessons,
        child: PagedListView<Lesson>(
          items: lessons,
          padding: AppSpacing.page,
          hasMore: provider.hasMore,
          isLoadingMore: provider.isLoadingMore,
          loadMoreError: provider.loadMoreError,
          onLoadMore: provider.loadMore,
          itemBuilder: (context, lesson) => LessonCard(lesson: lesson),
        ),
      ),
    );
  }

  String _emptyMessage(LessonProvider provider) {
    if (provider.selectedSituation != null) {
      return 'Chưa có bài học cho chủ đề này ở trình độ đang chọn';
    }
    if (provider.selectedLevel != null) {
      return 'Chưa có bài học ở trình độ ${provider.selectedLevel}';
    }
    return 'Chưa có bài học nào';
  }
}
