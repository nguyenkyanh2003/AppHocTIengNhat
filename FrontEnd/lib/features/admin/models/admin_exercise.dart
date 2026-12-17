import '../../exercise/models/exercise.dart';

/// Bộ lọc trạng thái của màn quản lý bài tập, dịch thẳng sang query của API.
enum AdminExerciseFilter {
  all('Tất cả'),
  active('Đang hiện', status: 'active'),
  hidden('Đang ẩn', status: 'hidden');

  const AdminExerciseFilter(this.label, {this.status});

  final String label;
  final String? status;
}

/// Loại bài tập, khớp enum `type` của model `Exercise` ở backend.
const exerciseTypes = ['Từ vựng', 'Ngữ pháp', 'Kanji', 'Tổng hợp'];

/// Một bài tập ở màn quản trị: kèm tên bài học và cờ ẩn/hiện. Ở danh sách thì
/// chưa có câu hỏi, chỉ có số câu.
class AdminExercise {
  const AdminExercise({required this.definition, this.lessonTitle = '', this.isActive = true});

  factory AdminExercise.fromJson(Map<String, dynamic> json) {
    final lesson = json['lesson_id'];
    return AdminExercise(
      definition: Exercise.fromJson(json),
      lessonTitle: lesson is Map ? lesson['title'] as String? ?? '' : '',
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  /// Bài trống để soạn mới.
  static const blank = AdminExercise(
    definition: Exercise(id: '', title: '', type: 'Tổng hợp', level: 'N5'),
  );

  final Exercise definition;
  final String lessonTitle;

  /// `false` là đang ẩn: người học không thấy, kết quả đã nộp vẫn giữ.
  final bool isActive;

  String get id => definition.id;
}

/// Nội dung form soạn bài tập gửi lên server.
class ExerciseDraft {
  const ExerciseDraft({
    required this.lessonId,
    required this.title,
    required this.type,
    required this.level,
    required this.description,
    required this.timeLimit,
    required this.passScore,
    required this.isActive,
    required this.questions,
  });

  final String lessonId;
  final String title;
  final String type;
  final String level;
  final String description;

  /// Phút; `0` là không giới hạn.
  final int timeLimit;
  final int passScore;
  final bool isActive;

  /// Câu và đáp án có sẵn giữ `id` cũ: kết quả người học đã nộp trỏ tới chúng.
  final List<Question> questions;

  Map<String, dynamic> toJson() => {
        'lesson_id': lessonId,
        'title': title,
        'type': type,
        'level': level,
        'description': description,
        'time_limit': timeLimit,
        'pass_score': passScore,
        'is_active': isActive,
        'questions': [
          for (final question in questions)
            {
              if (question.id.isNotEmpty) '_id': question.id,
              'content': question.content,
              'explanation': question.explanation ?? '',
              'answers': [
                for (final answer in question.answers)
                  {
                    if (answer.id.isNotEmpty) '_id': answer.id,
                    'content': answer.content,
                    'is_correct': answer.isCorrect,
                  },
              ],
            },
        ],
      };
}
