import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../lessons/models/lesson.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../models/next_lesson.dart';

/// Phần "hôm nay học gì" của Trang chủ: bài học tiếp theo và từ mới hôm nay.
typedef HomeToday = ({NextLesson? nextLesson, Vocabulary? wordOfDay});

/// Dữ liệu riêng của Trang chủ.
///
/// Một lời gọi `/progress/home/today` thay cho bốn, năm request nối nhau (tiến
/// độ bài, danh sách bài của trình độ, đếm từ, lấy một từ). Server trả nguyên
/// dạng của các endpoint cũ nên app dùng lại parser sẵn có, và luật chọn bài
/// tiếp theo ([pickNextLesson]) vẫn chỉ nằm ở đây.
class HomeService {
  HomeService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  /// [fallbackLevel]: trình độ trong hồ sơ, dùng khi chưa học bài nào (server
  /// lấy trình độ của bài vừa học gần nhất). [wordLevel]: trình độ của từ mới.
  Future<HomeToday> loadToday({
    required String fallbackLevel,
    required String wordLevel,
    required DateTime today,
  }) async {
    final query = Uri(queryParameters: {
      'level': fallbackLevel,
      'word_level': wordLevel,
      'day': '${dayNumber(today)}',
    }).query;
    final data = dataOf(await _api.get('/progress/home/today?$query'));
    if (data is! Map) throw ServerException('Máy chủ trả về dữ liệu không đúng định dạng.');

    final level = data['lesson_level']?.toString() ?? fallbackLevel;
    final progress = [
      for (final entry in (data['lesson_progress'] as List? ?? const []).whereType<Map>())
        LessonProgressSummary.tryParse(Map<String, dynamic>.from(entry)),
    ].whereType<LessonProgressSummary>().toList();
    final lessons = [
      for (final lesson in (data['lessons'] as List? ?? const []).whereType<Map>())
        Lesson.fromJson(Map<String, dynamic>.from(lesson)),
    ];
    final word = data['word_of_day'];

    return (
      nextLesson: pickNextLesson(level: level, lessons: lessons, progress: progress),
      wordOfDay: word is Map ? Vocabulary.fromJson(Map<String, dynamic>.from(word)) : null,
    );
  }
}

/// Số thứ tự ngày theo lịch (không theo giờ), để từ của ngày đổi đúng lúc nửa
/// đêm và không nhảy khi đổi múi giờ mùa hè.
int dayNumber(DateTime day) => DateTime.utc(day.year, day.month, day.day)
    .difference(DateTime.utc(2024))
    .inDays;
