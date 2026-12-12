import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../home/models/next_lesson.dart';
import '../models/course_path.dart';
import 'lesson_service.dart';

/// Lộ trình một trình độ, ghép từ hai API sẵn có — không thêm endpoint nào.
///
/// `/lesson-progress/lessons` cho tiến độ, `/lesson` cho danh sách bài của trình
/// độ — cùng hai nguồn mà `/progress/home/today` ghép cho Trang chủ.
class CoursePathService {
  CoursePathService({ApiClient? apiClient, LessonService? lessonService})
      : _api = apiClient ?? ApiClient(),
        _lessons = lessonService ?? LessonService();

  final ApiClient _api;
  final LessonService _lessons;

  /// Lấy một trang đủ rộng thay vì lật trang: lộ trình phải thấy được từ đầu
  /// tới cuối mới trả lời được "còn bao xa".
  ///
  /// Đúng 50 như `HOME_LESSON_LIMIT` của server, nên thẻ "Bài học tiếp theo" ở
  /// Trang chủ và màn này chọn bài trong cùng một danh sách.
  static const int _lessonLimit = 50;

  Future<CoursePath> load({required String level}) async {
    final raw = dataOf(await _api.get('/lesson-progress/lessons'));
    final progress = (raw is List ? raw : const [])
        .whereType<Map>()
        .map((entry) => LessonProgressSummary.tryParse(
            Map<String, dynamic>.from(entry)))
        .whereType<LessonProgressSummary>()
        .toList();

    final page = await _lessons.list(level: level, limit: _lessonLimit);
    return buildCoursePath(
        level: level, lessons: page.items, progress: progress);
  }
}
