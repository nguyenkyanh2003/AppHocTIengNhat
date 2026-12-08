import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/features/home/models/next_lesson.dart';
import 'package:apphoctiengnnhat/features/home/services/home_service.dart';
import 'package:apphoctiengnnhat/features/home/screens/home_screen.dart';
import 'package:apphoctiengnnhat/features/home/widgets/home_header.dart';
import 'package:apphoctiengnnhat/features/home/widgets/tonight_plan_card.dart';
import 'package:apphoctiengnnhat/features/streaks/models/user_streak.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';

Lesson _lesson(String id, int order) => Lesson.fromJson({
      '_id': id,
      'title': 'Bài $order',
      'level': 'N4',
      'order': order,
      'createdAt': '2026-09-01T00:00:00Z',
      'updatedAt': '2026-09-01T00:00:00Z',
    });

LessonProgressSummary _progress(String id, {required bool done, required int day}) =>
    LessonProgressSummary(lessonId: id, isCompleted: done, lastStudiedAt: DateTime(2026, 9, day));

final _lessons = [for (var i = 1; i <= 5; i++) _lesson('l$i', i)];

void main() {
  group('chọn bài học tiếp theo', () {
    test('chưa học bài nào: bài đầu tiên của trình độ', () {
      final next = pickNextLesson(level: 'N4', lessons: _lessons, progress: const [])!;
      expect(next.lesson!.id, 'l1');
      expect(next.inProgress, isFalse);
      expect((next.completedInLevel, next.totalInLevel), (0, 5));
    });

    test('bài gần nhất đang học dở: học tiếp chính bài đó', () {
      final next = pickNextLesson(level: 'N4', lessons: _lessons, progress: [
        _progress('l1', done: true, day: 1),
        _progress('l3', done: false, day: 5),
      ])!;
      expect(next.lesson!.id, 'l3');
      expect(next.inProgress, isTrue);
      expect(next.completedInLevel, 1);
    });

    test('bài gần nhất đã xong: bài chưa xong đầu tiên đứng sau nó', () {
      final next = pickNextLesson(level: 'N4', lessons: _lessons, progress: [
        _progress('l2', done: true, day: 3),
        _progress('l4', done: true, day: 2),
      ])!;
      expect(next.lesson!.id, 'l3');
      expect(next.completedInLevel, 2);
    });

    test('bài cuối đã xong mà còn bài bỏ dở phía trước: quay về bài chưa xong đầu tiên', () {
      final next = pickNextLesson(level: 'N4', lessons: _lessons, progress: [
        _progress('l5', done: true, day: 9),
      ])!;
      expect(next.lesson!.id, 'l1');
    });

    test('xong hết: không còn bài nào, tiến độ đầy', () {
      final next = pickNextLesson(level: 'N4', lessons: _lessons, progress: [
        for (final lesson in _lessons) _progress(lesson.id, done: true, day: lesson.order),
      ])!;
      expect(next.levelFinished, isTrue);
      expect(next.levelProgress, 1);
    });

    test('tiến độ của bài trình độ khác không bị tính', () {
      final next = pickNextLesson(level: 'N4', lessons: _lessons, progress: [
        _progress('n5-bai-1', done: true, day: 20),
      ])!;
      expect(next.lesson!.id, 'l1');
      expect(next.completedInLevel, 0);
    });

    test('trình độ không có bài: null', () {
      expect(pickNextLesson(level: 'N2', lessons: const [], progress: const []), isNull);
    });

    test('đọc tiến độ từ API, bỏ dòng có bài đã bị xoá', () {
      expect(LessonProgressSummary.tryParse({'lesson': null, 'is_completed': true}), isNull);
      final entry = LessonProgressSummary.tryParse({
        'lesson': {'_id': 'l2', 'level': 'N4'},
        'is_completed': true,
        'last_studied_at': '2026-09-27T19:00:27.000Z',
      })!;
      expect((entry.lessonId, entry.isCompleted), ('l2', true));
    });
  });

  test('lời chào theo buổi và thứ', () {
    expect(homeKicker(DateTime(2026, 12, 7, 6)), 'Sáng thứ Hai');
    expect(homeKicker(DateTime(2026, 12, 8, 12)), 'Trưa thứ Ba');
    expect(homeKicker(DateTime(2026, 12, 12, 15)), 'Chiều thứ Bảy');
    expect(homeKicker(DateTime(2026, 12, 13, 21)), 'Tối Chủ nhật');
    expect(homeKicker(DateTime(2026, 12, 7, 2)), 'Tối thứ Hai', reason: 'sau nửa đêm vẫn là buổi tối');
    expect(tonightPeriod(DateTime(2026, 12, 7, 20)), 'Tối nay');
    expect(tonightPeriod(DateTime(2026, 12, 7, 8)), 'Sáng nay');
  });

  group('tình huống Trang chủ', () {
    NextLesson path({int done = 0, bool inProgress = false}) => NextLesson(
        level: 'N5', lesson: null, inProgress: inProgress, completedInLevel: done, totalInLevel: 12);
    UserStreak streak({int xp = 0, int days = 0, int today = 0}) => UserStreak(
          id: 's',
          userId: 'u',
          currentStreak: days,
          longestStreak: days,
          totalXP: xp,
          level: 1,
          activityDates: const [],
          xpHistory: const [],
          xpToNextLevel: 100,
          dailyGoal: DailyGoalProgress(todayXp: today),
        );

    test('chưa tải xong: coi như có việc, không chào nhầm người mới', () {
      expect(tonightMode(streak: null, next: path(), dueCount: 0), TonightMode.plan);
      expect(tonightMode(streak: streak(), next: null, dueCount: 0), TonightMode.plan);
      expect(tonightMode(streak: streak(), next: path(), dueCount: null), TonightMode.plan);
    });

    test('chưa có XP, chưa học bài, không thẻ đến hạn: người mới', () {
      expect(tonightMode(streak: streak(), next: path(), dueCount: 0), TonightMode.newcomer);
      expect(tonightMode(streak: streak(), next: path(inProgress: true), dueCount: 0), TonightMode.plan);
      expect(tonightMode(streak: streak(xp: 30, days: 2), next: path(done: 1), dueCount: 0), TonightMode.plan);
    });

    test('đủ mục tiêu và hết thẻ: xong hôm nay; còn thẻ thì vẫn có việc', () {
      final reached = streak(xp: 200, days: 4, today: 20);
      expect(tonightMode(streak: reached, next: path(done: 3), dueCount: 0), TonightMode.done);
      expect(tonightMode(streak: reached, next: path(done: 3), dueCount: 5), TonightMode.plan);
    });
  });

  test('từ của ngày: đổi theo ngày, giữ nguyên trong ngày', () {
    expect(dayNumber(DateTime(2026, 9, 27, 0, 1)), dayNumber(DateTime(2026, 9, 27, 23, 59)));
    expect(dayNumber(DateTime(2026, 9, 28)), dayNumber(DateTime(2026, 9, 27)) + 1);
  });
}
