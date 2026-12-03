import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/home/models/next_lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/models/course_path.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';

Lesson _lesson(String id, int order, {String level = 'N5'}) =>
    Lesson.fromJson({
      '_id': id,
      'title': 'Tình huống: Bài $order',
      'level': level,
      'order': order,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    });

LessonProgressSummary _done(String id, {int day = 1}) =>
    LessonProgressSummary(
      lessonId: id,
      isCompleted: true,
      lastStudiedAt: DateTime.utc(2026, 1, day),
    );

LessonProgressSummary _started(String id, {int day = 1}) =>
    LessonProgressSummary(
      lessonId: id,
      isCompleted: false,
      lastStudiedAt: DateTime.utc(2026, 1, day),
    );

void main() {
  final lessons = [_lesson('a', 1), _lesson('b', 2), _lesson('c', 3)];

  test('chưa học bài nào thì bài đầu là chặng đang học, còn lại là chưa học', () {
    final path =
        buildCoursePath(level: 'N5', lessons: lessons, progress: const []);

    expect(path.steps.map((s) => s.state), [
      CourseStepState.current,
      CourseStepState.todo,
      CourseStepState.todo,
    ]);
    expect(path.doneCount, 0);
    expect(path.total, 3);
    expect(path.isFinished, isFalse);
    expect(path.current?.lesson.id, 'a');
  });

  test('chặng đang học là đúng bài mà Trang chủ dẫn tới', () {
    final progress = [_done('a', day: 1), _started('b', day: 2)];
    final path =
        buildCoursePath(level: 'N5', lessons: lessons, progress: progress);
    final next =
        pickNextLesson(level: 'N5', lessons: lessons, progress: progress);

    expect(path.current?.lesson.id, next?.lesson?.id,
        reason: 'Lộ trình và thẻ "Bài học tiếp theo" không được chỉ hai bài khác nhau');
    expect(path.current?.lesson.id, 'b');
    expect(path.steps.first.state, CourseStepState.done);
  });

  test('bài sắp xếp theo thứ tự khoá học, không theo thứ tự API trả về', () {
    final path = buildCoursePath(
      level: 'N5',
      lessons: [_lesson('c', 3), _lesson('a', 1), _lesson('b', 2)],
      progress: const [],
    );

    expect(path.steps.map((s) => s.lesson.order), [1, 2, 3]);
  });

  test('học xong cả trình độ thì không còn chặng đang học', () {
    final path = buildCoursePath(
      level: 'N5',
      lessons: lessons,
      progress: [_done('a'), _done('b'), _done('c')],
    );

    expect(path.doneCount, 3);
    expect(path.progress, 1);
    expect(path.isFinished, isTrue);
    expect(path.current, isNull);
  });

  test('tiến độ của trình độ khác không được tính vào lộ trình này', () {
    final path = buildCoursePath(
      level: 'N5',
      lessons: lessons,
      progress: [_done('a'), _done('bai-n4-nao-do')],
    );

    expect(path.doneCount, 1);
    expect(path.total, 3);
  });

  test('trình độ chưa có bài nào thì lộ trình rỗng, không chia cho 0', () {
    final path =
        buildCoursePath(level: 'N2', lessons: const [], progress: const []);

    expect(path.steps, isEmpty);
    expect(path.progress, 0);
    expect(path.isFinished, isFalse);
    expect(path.current, isNull);
  });
}
