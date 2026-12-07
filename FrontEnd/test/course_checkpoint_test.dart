import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/home/models/next_lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/models/course_checkpoint.dart';
import 'package:apphoctiengnnhat/features/lessons/models/course_path.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/providers/checkpoint_review_provider.dart';
import 'package:apphoctiengnnhat/features/lessons/providers/course_path_provider.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/checkpoint_review_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/course_path_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/services/checkpoint_progress_service.dart';
import 'package:apphoctiengnnhat/features/lessons/services/course_path_service.dart';
import 'package:apphoctiengnnhat/features/lessons/services/lesson_service.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';
import 'package:apphoctiengnnhat/features/vocabulary/services/vocabulary_service.dart';

Lesson _lesson(String id, int order) => Lesson.fromJson({
      '_id': id,
      'title': 'Tình huống: Bài $order',
      'level': 'N5',
      'order': order,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    });

LessonProgressSummary _done(String id) =>
    LessonProgressSummary(lessonId: id, isCompleted: true, lastStudiedAt: DateTime.utc(2026, 1, 1));

CoursePath _path(int count, {int done = 0, Set<String> passed = const {}}) => buildCoursePath(
      level: 'N5',
      lessons: [for (var i = 1; i <= count; i++) _lesson('l$i', i)],
      progress: [for (var i = 1; i <= done; i++) _done('l$i')],
    ).withPassedCheckpoints(passed);

Map<String, dynamic> _word(String id) => {'_id': id, 'word': '語$id', 'hiragana': 'ご$id', 'meaning': 'nghĩa $id'};

/// Mỗi bài ba từ; từ `w1` có ở cả bài 1 lẫn bài 2 để thử loại trùng.
class _FakeLessons extends LessonService {
  final asked = <String>[];

  @override
  Future<LessonDetail> detail(String id) async {
    asked.add(id);
    return LessonDetail(
      lesson: _lesson(id, int.parse(id.substring(1))),
      vocabularies: [
        if (id == 'l2') _word('w1'),
        for (var i = 0; i < 3; i++) _word('$id-$i'),
        if (id == 'l1') _word('w1'),
      ],
      kanjis: const [],
      grammars: const [],
    );
  }
}

class _FakeVocabulary extends VocabularyService {
  final added = <String>[];
  bool fail = false;

  @override
  Future<void> markAsLearned(String vocabularyId) async {
    if (fail) throw Exception('mất mạng');
    added.add(vocabularyId);
  }
}

class _MemoryProgress extends CheckpointProgressService {
  final saved = <String, Set<String>>{};

  @override
  Future<Set<String>> passed(String userKey) async => {...?saved[userKey]};

  @override
  Future<void> markPassed(String userKey, String checkpointKey) async =>
      (saved[userKey] ??= {}).add(checkpointKey);
}

CheckpointReviewProvider _review({
  _FakeLessons? lessons,
  _FakeVocabulary? vocabulary,
  _MemoryProgress? progress,
}) =>
    CheckpointReviewProvider(
      lessonIds: const ['l1', 'l2', 'l3', 'l4'],
      userKey: 'u1',
      lessons: lessons ?? _FakeLessons(),
      vocabulary: vocabulary ?? _FakeVocabulary(),
      progress: progress ?? _MemoryProgress(),
      shuffle: (_) {},
    );

/// Trả lời đúng [correct] câu đầu, sai các câu còn lại.
void _answerAll(CheckpointReviewProvider review, {required int correct}) {
  for (var q = 0; q < review.questions.length; q++) {
    final question = review.questions[q];
    review.answer(q, q < correct ? question.correctIndex : (question.correctIndex + 1) % 4);
  }
}

void main() {
  group('chặng ôn trên lộ trình', () {
    test('cứ bốn bài một chặng; nhóm cuối từ hai bài mới có chặng riêng', () {
      expect(
        [for (final c in _path(10).checkpoints) c.rangeLabel],
        ['bài 1–4', 'bài 5–8', 'bài 9–10'],
      );
      expect([for (final c in _path(9).checkpoints) c.rangeLabel], ['bài 1–4', 'bài 5–8']);
      expect(_path(1).checkpoints, isEmpty);
    });

    test('xong cả nhóm là sẵn sàng; đã qua lưu theo bài cuối nhóm', () {
      final path = _path(10, done: 5, passed: {'l4'});
      expect([for (final c in path.checkpoints) c.state],
          [CheckpointState.done, CheckpointState.upcoming, CheckpointState.upcoming]);
      expect(_path(10, done: 8).checkpoints.map((c) => c.state).take(2),
          [CheckpointState.ready, CheckpointState.ready]);
    });

    test('bộ câu lấy từ của cả nhóm, mỗi từ một lần, tối đa mười câu', () {
      final words = [
        for (var i = 0; i < 20; i++) Vocabulary(id: 'w${i % 14}', word: 'w$i', hiragana: '', meaning: 'm${i % 14}'),
      ];
      final quiz = buildCheckpointQuiz(words, shuffle: (_) {});
      expect(quiz, hasLength(checkpointQuestions));
      expect({for (final q in quiz) q.word.id}, hasLength(checkpointQuestions));
      expect(checkpointRequired(10), 8);
    });
  });

  group('lượt ôn', () {
    test('nạp từ của mọi bài trong chặng; đúng từ 8/10 là qua và lưu chặng', () async {
      final lessons = _FakeLessons();
      final progress = _MemoryProgress();
      final review = _review(lessons: lessons, progress: progress);

      await review.load();
      expect(lessons.asked, ['l1', 'l2', 'l3', 'l4']);
      expect(review.questions, hasLength(10));

      _answerAll(review, correct: 8);
      await review.finish();

      expect(review.passed, isTrue);
      expect(review.saved, isA<ViewData<void>>());
      expect(progress.saved['u1'], {'l4'});
    });

    test('sai quá hai câu thì chưa qua, không lưu; từ sai đưa được vào lịch ôn', () async {
      final vocabulary = _FakeVocabulary();
      final progress = _MemoryProgress();
      final review = _review(vocabulary: vocabulary, progress: progress);
      await review.load();

      _answerAll(review, correct: 7);
      await review.finish();

      expect(review.passed, isFalse);
      expect(progress.saved, isEmpty);
      expect(review.missed, hasLength(3));

      vocabulary.fail = true;
      await review.addMissedToReview();
      expect(review.reviewAdd.errorOrNull, contains('Chưa thêm được'));

      vocabulary.fail = false;
      await review.addMissedToReview();
      expect(review.reviewAdd.valueOrNull, 3);
      expect(vocabulary.added, [for (final word in review.missed) word.id]);
    });

    test('chưa trả lời hết thì không chấm; ôn lượt nữa xoá đáp án cũ', () async {
      final review = _review();
      await review.load();

      review.answer(0, 0);
      await review.finish();
      expect(review.isFinished, isFalse);

      _answerAll(review, correct: 10);
      await review.finish();
      review.restart();
      expect((review.isFinished, review.answerOf(0)), (false, null));
    });
  });

  testWidgets('lộ trình vẽ chặng ôn sau bài 4; chạm vào mở lượt ôn đúng các bài', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(initialLocation: '/roadmap', routes: [
      GoRoute(path: '/roadmap', builder: (context, state) => const CoursePathScreen()),
      GoRoute(
        path: '/roadmap/review',
        builder: (context, state) => Scaffold(body: Text('ôn ${state.uri.queryParameters}')),
      ),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(
          create: (_) => CoursePathProvider(service: _PathService(), checkpoints: _MemoryProgress()),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    ));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Chặng ôn bài 1–4, nên ôn bây giờ'), findsOneWidget);
    expect(find.bySemanticsLabel('Chặng ôn bài 5–6, nên làm sau bài 6'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Chặng ôn bài 1–4, nên ôn bây giờ'));
    await tester.pumpAndSettle();
    expect(find.text('ôn {lessons: l1,l2,l3,l4, label: bài 1–4}'), findsOneWidget);
  });

  testWidgets('màn ôn: trả lời hết mới chấm được, tổng kết báo qua chặng', (tester) async {
    tester.view.physicalSize = const Size(500, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final progress = _MemoryProgress();

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: CheckpointReviewScreen(
        lessonIds: const ['l1', 'l2', 'l3', 'l4'],
        label: 'bài 1–4',
        create: (_) => _review(progress: progress),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Ôn lại bài 1–4'), findsOneWidget);
    expect(find.text('Trả lời hết để xem kết quả (0/10)'), findsOneWidget);

    final review = Provider.of<CheckpointReviewProvider>(
      tester.element(find.text('Trả lời hết để xem kết quả (0/10)')),
      listen: false,
    );
    _answerAll(review, correct: 9);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();

    expect(find.text('9/10 câu đúng'), findsOneWidget);
    expect(find.text('Qua chặng ôn. Lộ trình đã đánh dấu chặng này.'), findsOneWidget);
    expect(find.text('Thêm 1 từ vào lịch ôn'), findsOneWidget);
    expect(progress.saved['u1'], {'l4'});
  });
}

/// Sáu bài, đã xong bốn bài đầu.
class _PathService extends CoursePathService {
  @override
  Future<CoursePath> load({required String level}) async => _path(6, done: 4);
}
