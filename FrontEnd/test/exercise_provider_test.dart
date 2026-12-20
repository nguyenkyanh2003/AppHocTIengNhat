import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/exercise/models/exercise.dart';
import 'package:apphoctiengnnhat/features/exercise/providers/exercise_provider.dart';
import 'package:apphoctiengnnhat/features/exercise/services/exercise_service.dart';

Exercise _exercise(String id) => Exercise(id: id, title: 'Bài $id', type: 'Từ vựng', level: 'N5');

ExerciseResult _result(String id) => ExerciseResult(
      id: id,
      exerciseId: 'e1',
      score: 100,
      correctAnswers: 1,
      totalQuestions: 1,
      timeSpent: 42,
      passed: true,
      createdAt: DateTime(2026, 11, 14),
    );

class _FakeService extends ExerciseService {
  Completer<void>? delay;
  final calls = <String>[];
  Object? failure;

  Future<T> _answer<T>(String call, T value) async {
    calls.add(call);
    if (delay != null) await delay!.future;
    if (failure != null) throw failure!;
    return value;
  }

  @override
  Future<List<Exercise>> listAll() => _answer('all', [_exercise('e1')]);

  @override
  Future<List<Exercise>> listByLesson(String lessonId) => _answer('lesson $lessonId', <Exercise>[]);

  @override
  Future<Exercise> detail(String id) => _answer('detail $id', _exercise(id));

  @override
  Future<ExerciseResult> submit(String exerciseId,
          {required Map<String, String> answers, required int timeSpent, required String attemptId}) =>
      _answer('submit $exerciseId $attemptId ${answers.length}', _result('moi'));

  @override
  Future<AnswerCheck> check(String exerciseId, {required String questionId, required String answerId}) =>
      _answer('check $questionId $answerId',
          AnswerCheck(questionId: questionId, answerId: answerId, isCorrect: answerId == 'a1', correctAnswerId: 'a1'));

  @override
  Future<Paged<ExerciseResult>> history({int page = 1, int limit = ExerciseService.pageSize}) =>
      _answer('history $page', Paged(items: [_result('r$page')], page: page, limit: limit, total: 2, totalPages: 2));

  @override
  Future<ExerciseResult> result(String id) => _answer('result $id', _result(id));

  @override
  Future<int> addMissedToReview(String resultId) => _answer('review $resultId', 2);
}

void main() {
  late _FakeService service;
  late ExerciseProvider provider;

  setUp(() {
    service = _FakeService();
    provider = ExerciseProvider(service: service);
  });

  test('tải mọi bài tập hoặc bài tập của một bài học qua ViewState; rỗng là data rỗng', () async {
    await provider.loadExercises();
    expect(provider.exercises.valueOrNull?.single.id, 'e1');

    await provider.loadExercises(lessonId: 'l1');
    expect(provider.exercises.valueOrNull, isEmpty);
    expect(service.calls, ['all', 'lesson l1']);
  });

  test('đề và kết quả tải theo id; mục khác còn sót coi như đang tải', () async {
    await provider.loadDetail('e1');
    await provider.loadResult('r1');

    expect(provider.detailOf('e1').valueOrNull?.title, 'Bài e1');
    expect(provider.detailOf('e2').isLoading, isTrue);
    expect(provider.resultOf('r1').valueOrNull?.id, 'r1');
  });

  test('nộp bài trả kết quả để màn chuyển trang; lỗi trả câu báo, cho nộp lại', () async {
    final submitted = await provider.submit('e1', answers: {'q1': 'a1'}, timeSpent: 42, attemptId: 'attempt-1');
    expect(submitted.valueOrNull?.id, 'moi');
    expect(provider.isSubmitting, isFalse);

    service.failure = ApiException('Mất kết nối');
    final failed = await provider.submit('e1', answers: {'q1': 'a1'}, timeSpent: 42, attemptId: 'attempt-1');
    expect(failed.errorOrNull, 'Mất kết nối');
    expect(service.calls.where((call) => call == 'submit e1 attempt-1 1'), hasLength(2));
  });

  test('nộp xong thì danh sách phía sau tăng số lượt làm; nộp lỗi thì không', () async {
    await provider.loadExercises();
    await provider.submit('e1', answers: {'q1': 'a1'}, timeSpent: 42, attemptId: 'attempt-1');
    expect(provider.exercises.valueOrNull?.single.totalAttempts, 1);

    service.failure = ApiException('Mất kết nối');
    await provider.submit('e1', answers: {'q1': 'a1'}, timeSpent: 42, attemptId: 'attempt-2');
    expect(provider.exercises.valueOrNull?.single.totalAttempts, 1);
  });

  test('chưa trả lời câu nào: không gửi lên server, báo ngay vì sao chưa nộp', () async {
    final submitted = await provider.submit('e1', answers: const {}, timeSpent: 42, attemptId: 'attempt-1');

    expect(submitted.errorOrNull, 'Bạn chưa trả lời câu nào nên bài chưa được nộp.');
    expect(service.calls, isEmpty, reason: 'server không nhận bài nộp rỗng');
    expect(provider.isSubmitting, isFalse);
  });

  test('Luyện: chấm câu một lần rồi khoá; chấm lỗi thì mở lại để chọn lại', () async {
    expect(provider.checkOf('q1'), isA<ViewIdle<AnswerCheck>>());

    final pending = provider.checkAnswer('e1', questionId: 'q1', answerId: 'a2');
    expect(provider.isLocked('q1'), isTrue, reason: 'đang chấm thì không nhận lần chọn thứ hai');
    await pending;
    expect(provider.checkOf('q1').valueOrNull?.isCorrect, isFalse);

    await provider.checkAnswer('e1', questionId: 'q1', answerId: 'a1');
    expect(service.calls, ['check q1 a2'], reason: 'lần chọn đầu mới được chấm');

    service.failure = ApiException('Mất kết nối');
    await provider.checkAnswer('e1', questionId: 'q2', answerId: 'a1');
    expect(provider.checkOf('q2').errorOrNull, 'Mất kết nối');
    expect(provider.isLocked('q2'), isFalse);

    service.failure = null;
    await provider.checkAnswer('e1', questionId: 'q2', answerId: 'a1');
    expect(provider.checkOf('q2').valueOrNull?.isCorrect, isTrue);
  });

  test('Luyện: bắt đầu lượt mới quên các câu đã chấm, kể cả câu đang chấm dở', () async {
    await provider.checkAnswer('e1', questionId: 'q1', answerId: 'a1');
    final pending = provider.checkAnswer('e1', questionId: 'q2', answerId: 'a1');

    provider.resetChecks();
    await pending;

    expect(provider.checkOf('q1'), isA<ViewIdle<AnswerCheck>>());
    expect(provider.checkOf('q2'), isA<ViewIdle<AnswerCheck>>(), reason: 'kết quả về muộn thuộc lượt cũ');
  });

  test('chấm lại cùng câu trong lượt mới thì kết quả cũ đến muộn bị bỏ', () async {
    final lateReply = Completer<void>();
    service.delay = lateReply;
    final old = provider.checkAnswer('e1', questionId: 'q1', answerId: 'a2');
    provider.resetChecks();
    service.delay = null;
    await provider.checkAnswer('e1', questionId: 'q1', answerId: 'a1');
    lateReply.complete();
    await old;
    expect(provider.checkOf('q1').valueOrNull?.answerId, 'a1');
  });

  test('lịch sử phân trang, tải thêm nối vào; lỗi hiện thành ViewFailure', () async {
    await provider.loadHistory();
    await provider.loadMore();
    expect(provider.history.valueOrNull?.map((result) => result.id), ['r1', 'r2']);

    service.failure = ApiException('Mất kết nối');
    await provider.loadHistory();
    expect(provider.history.errorOrNull, 'Mất kết nối');
  });

  test('đăng xuất xoá sạch', () async {
    await provider.loadExercises();
    await provider.loadDetail('e1');

    await provider.checkAnswer('e1', questionId: 'q1', answerId: 'a1');

    provider.clear();

    expect(provider.checkOf('q1'), isA<ViewIdle<AnswerCheck>>());

    expect(provider.exercises, isA<ViewIdle<List<Exercise>>>());
    expect(provider.detailOf('e1').isLoading, isTrue);
  });

  test('đưa câu sai vào lịch ôn: nhớ theo từng kết quả, lỗi thì bấm lại được, đăng xuất thì quên', () async {
    final service = _FakeService()..failure = NetworkException('Mất mạng');
    final provider = ExerciseProvider(service: service);
    addTearDown(provider.dispose);

    await provider.addMissedToReview('r1');
    expect(provider.reviewAddOf('r1').errorOrNull, isNotNull);

    service.failure = null;
    await Future.wait([provider.addMissedToReview('r1'), provider.addMissedToReview('r1')]);
    expect(provider.reviewAddOf('r1').valueOrNull, 2);
    expect(provider.reviewAddOf('r2'), isA<ViewIdle<int>>());
    expect(service.calls, ['review r1', 'review r1'], reason: 'bấm đúp chỉ gửi một lần');

    provider.clear();
    expect(provider.reviewAddOf('r1'), isA<ViewIdle<int>>());
  });
}
