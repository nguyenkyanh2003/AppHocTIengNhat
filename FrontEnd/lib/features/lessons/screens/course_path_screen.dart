import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_path.dart';
import '../models/lesson_level.dart';
import '../providers/course_path_provider.dart';
import '../widgets/course_path_view.dart';
import '../widgets/lesson_level_bar.dart';

/// Lộ trình: các bài của một trình độ theo đúng thứ tự khoá học, bài nào đã
/// xong, bài nào nên học tiếp.
///
/// Trước màn này, câu "mình đang ở đâu trong N5" chỉ được trả lời bằng một thanh
/// tiến độ nhỏ trong thẻ ở Trang chủ. Danh sách bài (`/lessons`) là nơi **tra**
/// bài theo chủ đề — nó phân trang, lọc, tìm kiếm, nên không bao giờ là con
/// đường. Hai màn hai việc.
class CoursePathScreen extends StatefulWidget {
  const CoursePathScreen({super.key});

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
      context
          .read<CoursePathProvider>()
          .open(defaultLevel: defaultLessonLevel(user?.currentLevel));
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoursePathProvider>();
    final userLevel =
        normalizeJlptLevel(context.watch<AuthProvider>().user?.currentLevel);

    return AppScaffold(
      title: 'Lộ trình',
      onRefresh: provider.reload,
      body: ContentWidthLimit(
        child: Column(
          children: [
            // Lộ trình luôn thuộc về **một** trình độ, nên không có "Mọi trình độ".
            LessonLevelBar(
              selectedLevel: provider.level,
              userLevel: userLevel,
              includeAllLevels: false,
              onChanged: (level) {
                if (level != null) provider.setLevel(level);
              },
            ),
            Expanded(
              child: AsyncView<CoursePath>(
                state: provider.path,
                onRetry: provider.reload,
                isEmpty: (path) => path.steps.isEmpty,
                emptyIcon: Icons.route_outlined,
                emptyTitle:
                    'Chưa có bài học nào ở trình độ ${provider.level ?? ''}'
                        .trim(),
                emptyMessage: 'Chọn một trình độ khác ở hàng trên.',
                builder: (context, path) => RefreshIndicator(
                  onRefresh: provider.reload,
                  child: SingleChildScrollView(
                    child: ContentPane(
                      padding: AppSpacing.page,
                      child: CoursePathView(
                        path: path,
                        onOpen: (lesson) =>
                            context.push('/lessons/${lesson.id}'),
                        onBrowseAll: () => context.push('/lessons'),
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
