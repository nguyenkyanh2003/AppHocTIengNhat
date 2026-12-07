import '../../vocabulary/models/vocabulary.dart';
import 'course_path.dart';
import 'lesson.dart';
import 'quick_quiz.dart';

/// Cứ bấy nhiêu bài thì có một chặng ôn — đủ dài để quên bớt, đủ ngắn để một
/// lượt ôn (mười câu) còn phủ được cả nhóm.
const int checkpointEvery = 4;

/// Số câu một lượt ôn.
const int checkpointQuestions = 10;

/// Tỉ lệ câu đúng để qua chặng.
const double checkpointPassRatio = 0.8;

/// Số câu đúng cần có trong [total] câu để qua chặng.
int checkpointRequired(int total) => (total * checkpointPassRatio).ceil();

enum CheckpointState {
  /// Đã qua (lưu trên máy này).
  done,

  /// Đã học xong cả nhóm bài, nên ôn bây giờ.
  ready,

  /// Còn bài trong nhóm chưa học. Vẫn mở được — app không khoá gì — nhưng
  /// lộ trình nói rõ nên làm sau.
  upcoming,
}

/// Một chặng ôn trên lộ trình: ôn lại từ của một nhóm bài liền nhau.
class CourseCheckpoint {
  const CourseCheckpoint({required this.lessons, required this.state});

  final List<Lesson> lessons;
  final CheckpointState state;

  /// Khoá lưu tiến độ: id bài cuối nhóm. Thêm bài vào cuối trình độ không đổi
  /// khoá của các chặng đã có.
  String get key => lessons.last.id;

  int get firstOrder => lessons.first.order;
  int get lastOrder => lessons.last.order;

  String get rangeLabel => firstOrder == lastOrder ? 'bài $firstOrder' : 'bài $firstOrder–$lastOrder';

  bool get isDone => state == CheckpointState.done;
  bool get isReady => state == CheckpointState.ready;
}

/// Chặng ôn của [path]: sau mỗi [checkpointEvery] bài, và một chặng cuối cho
/// nhóm bài lẻ còn lại nếu nhóm đó có từ hai bài (một bài thì đã có kiểm tra
/// nhanh cuối bài).
List<CourseCheckpoint> buildCheckpoints(CoursePath path, Set<String> passed) {
  final checkpoints = <CourseCheckpoint>[];
  for (var start = 0; start < path.steps.length; start += checkpointEvery) {
    final group = path.steps.skip(start).take(checkpointEvery).toList();
    if (group.length < 2) continue;
    final lessons = [for (final step in group) step.lesson];
    final state = passed.contains(lessons.last.id)
        ? CheckpointState.done
        : group.every((step) => step.isDone)
            ? CheckpointState.ready
            : CheckpointState.upcoming;
    checkpoints.add(CourseCheckpoint(lessons: lessons, state: state));
  }
  return checkpoints;
}

/// Bộ câu ôn từ những từ của cả nhóm bài.
///
/// Trộn từ trước rồi mới dựng câu bằng [buildQuickQuiz], nên mỗi lượt là một bộ
/// câu khác và đáp án nhiễu lấy từ bài khác trong nhóm — làm lại không thành
/// học thuộc vị trí. Từ trùng giữa các bài chỉ tính một lần.
List<QuizQuestion> buildCheckpointQuiz(List<Vocabulary> words, {void Function(List<Vocabulary>)? shuffle}) {
  final seen = <String>{};
  final pool = [
    for (final word in words)
      if (seen.add(word.id)) word,
  ];
  (shuffle ?? (list) => list.shuffle())(pool);
  return buildQuickQuiz(pool, size: checkpointQuestions);
}
