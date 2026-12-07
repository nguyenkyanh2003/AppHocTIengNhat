import '../../home/models/next_lesson.dart';
import 'course_checkpoint.dart';
import 'lesson.dart';

/// Trạng thái một chặng trên lộ trình.
///
/// Không có trạng thái "bị khoá": app không khoá bài nào — mở thẳng
/// `/lessons/:id` của bài cuối vẫn vào được. Vẽ ổ khoá ở đây là vẽ một luật
/// không tồn tại.
enum CourseStepState {
  /// Đã hoàn thành.
  done,

  /// Bài nên học tiếp — đúng bài mà thẻ "Bài học tiếp theo" ở Trang chủ dẫn tới.
  current,

  /// Chưa học, nhưng vẫn mở được.
  todo,
}

/// Một chặng của lộ trình: một bài học kèm trạng thái của nó.
class CourseStep {
  const CourseStep({required this.lesson, required this.state});

  final Lesson lesson;
  final CourseStepState state;

  bool get isDone => state == CourseStepState.done;
  bool get isCurrent => state == CourseStepState.current;
}

/// Lộ trình của một trình độ: các bài theo đúng thứ tự khoá học.
class CoursePath {
  const CoursePath({required this.level, required this.steps, this.passedCheckpoints = const {}});

  final String level;
  final List<CourseStep> steps;

  /// Khoá các chặng ôn đã qua (xem [CourseCheckpoint.key]).
  final Set<String> passedCheckpoints;

  /// Chặng ôn xen giữa các bài, theo thứ tự trên lộ trình.
  List<CourseCheckpoint> get checkpoints => buildCheckpoints(this, passedCheckpoints);

  CoursePath withPassedCheckpoints(Set<String> passed) =>
      CoursePath(level: level, steps: steps, passedCheckpoints: passed);

  int get total => steps.length;
  int get doneCount => steps.where((step) => step.isDone).length;

  double get progress => total == 0 ? 0 : doneCount / total;

  /// Chặng nên học tiếp, `null` khi đã xong cả trình độ (hoặc chưa có bài nào).
  CourseStep? get current {
    for (final step in steps) {
      if (step.isCurrent) return step;
    }
    return null;
  }

  bool get isFinished => total > 0 && doneCount == total;
}

/// Dựng lộ trình của một trình độ từ danh sách bài và tiến độ của người học.
///
/// "Bài nên học tiếp" đi qua đúng [pickNextLesson] mà Trang chủ dùng, nên lộ
/// trình và thẻ "Bài học tiếp theo" không bao giờ chỉ vào hai bài khác nhau.
/// [progress] có thể chứa bài của trình độ khác; chỉ tiến độ của bài trong
/// [lessons] được tính.
CoursePath buildCoursePath({
  required String level,
  required List<Lesson> lessons,
  required List<LessonProgressSummary> progress,
}) {
  final ordered = [...lessons]..sort((a, b) => a.order.compareTo(b.order));
  final ids = {for (final lesson in ordered) lesson.id};
  final completedIds = {
    for (final entry in progress)
      if (entry.isCompleted && ids.contains(entry.lessonId)) entry.lessonId
  };
  final nextId =
      pickNextLesson(level: level, lessons: ordered, progress: progress)
          ?.lesson
          ?.id;

  return CoursePath(
    level: level,
    steps: [
      for (final lesson in ordered)
        CourseStep(
          lesson: lesson,
          state: completedIds.contains(lesson.id)
              ? CourseStepState.done
              : lesson.id == nextId
                  ? CourseStepState.current
                  : CourseStepState.todo,
        ),
    ],
  );
}
