import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/home_provider.dart';
import '../models/course_checkpoint.dart';
import '../models/course_path.dart';
import '../models/lesson.dart';
import '../models/lesson_level.dart';
import '../providers/course_path_provider.dart';
import '../widgets/course_path_view.dart';
import '../widgets/course_level_tabs.dart';

/// Lộ trình: các bài của một trình độ theo đúng thứ tự khoá học, bài nào đã
/// xong, bài nào nên học tiếp.
///
/// Trước màn này, câu "mình đang ở đâu trong N5" chỉ được trả lời bằng một thanh
/// tiến độ nhỏ trong thẻ ở Trang chủ. Danh sách bài (`/lessons`) là nơi **tra**
/// bài theo chủ đề — nó phân trang, lọc, tìm kiếm, nên không bao giờ là con
/// đường. Hai màn hai việc.
class CoursePathScreen extends StatefulWidget {
  const CoursePathScreen({super.key, this.initialLevel});

  /// Trình độ mà lối vào chỉ định (`/roadmap?level=N4`).
  final String? initialLevel;

  @override
  State<CoursePathScreen> createState() => _CoursePathScreenState();
}

class _CoursePathScreenState extends State<CoursePathScreen> {
  @override
  void initState() {
    super.initState();
    // Nạp dữ liệu sẽ notifyListeners, nên phải đợi frame đầu dựng xong.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      context.read<CoursePathProvider>().open(
            level: normalizeJlptLevel(widget.initialLevel),
            // Cùng trình độ với thẻ lộ trình ở Trang chủ (bài vừa học gần nhất).
            defaultLevel: context.read<HomeProvider?>()?.nextLesson.valueOrNull?.level ??
                defaultLessonLevel(user?.currentLevel),
            userKey: user?.id ?? 'guest',
          );
    });
  }

  /// Mở một bài; học xong quay về thì tải lại để bài vừa học đổi trạng thái.
  Future<void> _openLesson(BuildContext context, Lesson lesson) async {
    final provider = context.read<CoursePathProvider>();
    await context.push('/lessons/${lesson.id}');
    await provider.reload();
  }

  /// Mở chặng ôn; quay về thì tải lại để mốc vừa qua đổi màu.
  Future<void> _openCheckpoint(
      BuildContext context, CourseCheckpoint checkpoint) async {
    final provider = context.read<CoursePathProvider>();
    await context.push(Uri(path: '/roadmap/review', queryParameters: {
      'lessons': [for (final lesson in checkpoint.lessons) lesson.id].join(','),
      'label': checkpoint.rangeLabel,
    }).toString());
    await provider.reload();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoursePathProvider>();
    final userLevel = normalizeJlptLevel(context.watch<AuthProvider>().user?.currentLevel);
    final loaded = provider.path.valueOrNull;

    return AppScaffold(
      title: 'Lộ trình',
      chromeless: true,
      body: ContentWidthLimit(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CozyTopBar(title: 'Lộ trình'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, AppSpacing.md, 20, 0),
              child: CourseLevelTabs(
                selected: provider.level,
                userLevel: userLevel,
                selectedMeta: loaded == null ? null : '${loaded.doneCount}/${loaded.total} bài',
                onChanged: provider.setLevel,
              ),
            ),
            Expanded(
              child: AsyncView<CoursePath>(
                state: provider.path,
                onRetry: provider.reload,
                isEmpty: (path) => path.steps.isEmpty,
                emptyIcon: Icons.route_outlined,
                emptyTitle: 'Chưa có bài học nào ở trình độ ${provider.level ?? ''}'.trim(),
                emptyMessage: 'Chọn một trình độ khác ở hàng trên.',
                builder: (context, path) => RefreshIndicator(
                  onRefresh: provider.reload,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ContentPane(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, AppSpacing.xxl),
                      child: CoursePathView(
                        path: path,
                        onOpen: (lesson) => _openLesson(context, lesson),
                        onBrowseAll: () => context.push('/lessons'),
                        onOpenKana: () => context.push('/kana'),
                        onOpenCheckpoint: (checkpoint) => _openCheckpoint(context, checkpoint),
                      ),
                    ),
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
