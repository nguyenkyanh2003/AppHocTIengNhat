import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/network/api_envelope.dart';
import 'package:apphoctiengnnhat/features/jlpt/models/jlpt_models.dart';
import 'package:apphoctiengnnhat/features/jlpt/providers/jlpt_exam_provider.dart';
import 'package:apphoctiengnnhat/features/jlpt/providers/jlpt_provider.dart';
import 'package:apphoctiengnnhat/features/jlpt/services/jlpt_draft_store.dart';
import 'package:apphoctiengnnhat/features/jlpt/services/jlpt_service.dart';

JLPTExamBrief _brief(String id) => JLPTExamBrief(id: id, title: 'Đề $id', level: 'N5');

const _question = JLPTQuestion(mondai: 1, questionText: 'A', choices: ['1', '2'], correctAnswer: 1);

JLPTExamDetail _exam(String id) => JLPTExamDetail(id: id, title: 'Đề $id', level: 'N5', timeLimit: 1, mojiGoi: const [_question]);

const _result = JLPTSubmitResult(totalScore: 120, passMark: 80, passed: true, duration: 30);

class _FakeService extends JLPTService {
  final calls = <String>[];
  Object? failure;
  Map<String, int>? submitted;
  String? attemptId;

  /// Giữ bài nộp lại giữa chừng, như mạng chậm.
  Completer<void>? gate;
  Completer<void>? solutionsGate;

  Future<T> _answer<T>(String call, T value) async {
    calls.add(call);
    if (failure != null) throw failure!;
    return value;
  }

  @override
  Future<Paged<JLPTExamBrief>> list({String? level, int? year, int? month, int page = 1, int limit = JLPTService.pageSize}) =>
      _answer('list $page ${level ?? '*'}', Paged(items: [_brief('p$page')], page: page, limit: limit, total: 2, totalPages: 2));

  @override
  Future<JLPTExamDetail> detail(String id) => _answer('detail $id', _exam(id));

  @override
  Future<JLPTSubmitResult> submit(String id, {required String attemptId, required Map<String, int> answers, required int timeSpent}) {
    submitted = answers;
    this.attemptId = attemptId;
    final hold = gate;
    if (hold == null) return _answer('submit $id', _result);
    return hold.future.then((_) => _answer('submit $id', _result));
  }

  @override
  Future<List<JLPTQuestion>> solutions(String id) async {
    if (solutionsGate != null) await solutionsGate!.future;
    return _answer('solutions $id', const [_question]);
  }
}

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

  test('danh sách đề: lọc cấp độ tải lại từ trang đầu, cuộn thì tải thêm', () async {
    final provider = JLPTProvider(service: service);

    await provider.loadExams(level: 'N4');
    await provider.loadMore();

    expect(service.calls, ['list 1 N4', 'list 2 N4']);
    expect(provider.exams.valueOrNull?.map((exam) => exam.id), ['p1', 'p2']);
    expect(provider.level, 'N4');
  });

  group('một lượt thi', () {
    late JLPTExamProvider provider;
    late MemoryJlptDraftStore drafts;

    setUp(() {
      drafts = MemoryJlptDraftStore();
      provider = JLPTExamProvider(service: service, drafts: drafts);
    });
    tearDown(() => provider.dispose());

    test('mở đề thì đặt đồng hồ theo thời lượng đề; lỗi tải hiện thành ViewFailure', () async {
      await provider.loadExam('e1');
      expect(provider.examOf('e1').valueOrNull?.title, 'Đề e1');
      expect(provider.secondsLeft, 60);

      service.failure = ApiException('Mất kết nối');
      await provider.loadExam('e2');
      expect(provider.examOf('e2').errorOrNull, 'Mất kết nối');
    });

    test('nộp bài gửi câu đã chọn, khoá bài làm và tải đáp án', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);

      expect(await provider.submit(), isNull);

      expect(service.submitted, {'moji-0': 1});
      expect((provider.hasSubmitted, provider.result?.totalScore), (true, 120));
      expect(provider.solutions.single.correctAnswer, 1);

      provider.setAnswer('moji-0', 0);
      expect(provider.answers['moji-0'], 1, reason: 'nộp rồi thì không đổi được bài làm');
    });

    test('chưa chọn đáp án nào: không gửi lên server, báo ngay vì sao chưa nộp', () async {
      await provider.loadExam('e1');

      expect(await provider.submit(), 'Bạn chưa chọn đáp án nào nên bài chưa được nộp.');
      expect(service.calls.where((call) => call.startsWith('submit')), isEmpty);
      expect(provider.hasSubmitted, isFalse);
    });

    test('nộp lỗi trả câu báo lỗi và cho nộp lại', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      service.failure = ApiException('Máy chủ đang bận');

      expect(await provider.submit(), 'Máy chủ đang bận');
      expect((provider.hasSubmitted, provider.isSubmitting), (false, false));
    });

    test('chọn đáp án là lưu nháp; mở lại đề thì làm tiếp đúng lượt thi đó', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      await pumpEventQueue();
      final saved = drafts.drafts['e1']!;
      expect(saved.answers, {'moji-0': 1});

      // Đề đã bớt câu sau khi lưu nháp: câu không còn trong đề thì bỏ.
      drafts.drafts['e1'] = JlptExamDraft(
          examId: 'e1', attemptId: saved.attemptId, answers: const {'moji-0': 1, 'moji-9': 0}, secondsLeft: 42, savedAt: DateTime.now());
      final reopened = JLPTExamProvider(service: service, drafts: drafts);
      addTearDown(reopened.dispose);
      await reopened.loadExam('e1');

      expect(reopened.answers, {'moji-0': 1});
      expect((reopened.secondsLeft, reopened.hasUnsavedWork), (42, true));
      expect(reopened.takeRestoredCount(), 1);
      expect(reopened.takeRestoredCount(), 0, reason: 'chỉ báo khôi phục một lần');

      expect(await reopened.submit(), isNull);
      expect(service.attemptId, saved.attemptId, reason: 'làm tiếp rồi nộp vẫn là lượt thi cũ, không chấm hai lần');
      expect(drafts.drafts, isEmpty, reason: 'nộp xong thì bỏ nháp');
    });

    test('chưa chọn câu nào thì rời màn không để lại nháp', () async {
      await provider.loadExam('e1');
      await provider.pause();

      expect(drafts.drafts, isEmpty);
      expect(provider.hasUnsavedWork, isFalse);
    });

    test('rời màn ghi thời gian còn lại vào nháp', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 0);
      provider.clock.value = 17;
      await provider.pause();

      expect(drafts.drafts['e1']?.secondsLeft, 17);
    });

    test('làm lại từ đầu: bỏ bài làm và nháp, đồng hồ đủ giờ, lượt thi mới', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      await provider.pause();
      final firstAttempt = drafts.drafts['e1']!.attemptId;
      provider.clock.value = 5;

      await provider.restart();
      provider.setAnswer('moji-0', 0);
      await provider.submit();

      expect(provider.secondsLeft, 60);
      expect(service.submitted, {'moji-0': 0});
      expect(service.attemptId, isNot(firstAttempt));
    });

    test('hết giờ mà chưa nộp thì báo timeUp; đã nộp thì không', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      expect(provider.timeUp, isFalse);
      provider.clock.value = 0;
      expect(provider.timeUp, isTrue);

      await provider.submit();
      expect(provider.timeUp, isFalse);
    });

    test('hết giờ thì bài làm chốt lại: không chọn thêm hay đổi được', () async {
      await provider.loadExam('e1');
      expect(provider.canAnswer, isTrue);
      provider.clock.value = 0;

      expect(provider.canAnswer, isFalse);
      provider.setAnswer('moji-0', 1);
      expect(provider.answers, isEmpty, reason: 'chọn sau khi hết giờ không được tính, cũng không kích hoạt thu bài');
      expect(await provider.submit(), 'Đã hết giờ mà chưa có câu nào được chọn nên không có bài để nộp.');
    });

    test('đang nộp thì không đổi được lựa chọn: màn khớp với bộ đáp án đã gửi', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      service.gate = Completer();

      final pending = provider.submit();
      expect((provider.isSubmitting, provider.canAnswer), (true, false));
      provider.setAnswer('moji-0', 0);
      expect(provider.answers['moji-0'], 1);

      service.gate!.complete();
      expect(await pending, isNull);
      expect(service.submitted, {'moji-0': 1});
    });

    test('hết giờ mà nộp lỗi thì nộp lại đúng bộ đáp án đã chốt', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      final attempt = (await drafts.read('e1'))?.attemptId;
      provider.clock.value = 0;
      service.failure = ApiException('Mất kết nối');

      expect(await provider.submit(), 'Mất kết nối');
      provider.setAnswer('moji-0', 0);

      service.failure = null;
      expect(await provider.submit(), isNull);
      expect(service.submitted, {'moji-0': 1});
      expect(service.attemptId, attempt, reason: 'nộp lại cùng lượt thi nên không bị chấm hai lần');
    });

    test('nộp đề A chậm không khoá đề B hay ghi đè đáp án của B', () async {
      await provider.loadExam('A');
      provider.setAnswer('moji-0', 1);
      service.gate = Completer();
      final pending = provider.submit();
      await provider.pause();
      await provider.loadExam('B');
      await provider.pause(examId: 'A');
      expect(provider.canAnswer, isTrue);
      provider.setAnswer('moji-0', 0);
      service.gate!.complete();
      await pending;

      expect(provider.hasSubmitted, isFalse);
      expect(provider.canAnswer, isTrue);
      expect(provider.answers, {'moji-0': 0});
      expect(drafts.drafts.keys, ['B']);
      expect(provider.solutions, isEmpty);
    });

    test('lời giải về chậm không xuất hiện ở đề mới', () async {
      await provider.loadExam('A');
      provider.setAnswer('moji-0', 1);
      service.solutionsGate = Completer();
      final pending = provider.submit();
      await pumpEventQueue();
      expect(provider.hasSubmitted, isTrue);
      await provider.loadExam('B');
      service.solutionsGate!.complete();
      await pending;
      expect(provider.solutions, isEmpty);
      expect(provider.canAnswer, isTrue);
    });

    test('mở lại cùng đề khi đang nộp không khôi phục nháp đã chấm', () async {
      await provider.loadExam('A');
      provider.setAnswer('moji-0', 1);
      service.gate = Completer();
      final pending = provider.submit();
      await provider.pause();
      final reopened = provider.loadExam('A');
      service.gate!.complete();
      await pending;
      await reopened;
      expect(provider.answers, isEmpty);
      expect(provider.canAnswer, isTrue);
    });

    test('đăng xuất bỏ lượt thi đang mở và mọi nháp trên máy', () async {
      await provider.loadExam('e1');
      provider.setAnswer('moji-0', 1);
      await pumpEventQueue();

      provider.clear();
      await pumpEventQueue();

      expect(provider.answers, isEmpty);
      expect(drafts.drafts, isEmpty);
      expect(provider.answeredCount, 0);
      expect(provider.examOf('e1').isLoading, isTrue, reason: 'không còn đề nào đang mở');
    });
  });

  group('nháp trên máy', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('ghi rồi đọc lại; quá 7 ngày thì bỏ; xoá hết chỉ đụng nháp bài thi', () async {
      var now = DateTime(2026, 12, 1);
      final store = LocalJlptDraftStore(now: () => now);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('flutter.theme_mode', 'dark');

      await store.write(JlptExamDraft(examId: 'e1', attemptId: 'a1', answers: const {'moji-0': 2}, secondsLeft: 90, savedAt: now));
      final read = await store.read('e1');
      expect((read?.attemptId, read?.secondsLeft), ('a1', 90));
      expect(read?.answers, {'moji-0': 2});

      now = now.add(const Duration(days: 8));
      expect(await store.read('e1'), isNull);

      await store.write(JlptExamDraft(examId: 'e2', attemptId: 'a2', answers: const {'moji-0': 1}, secondsLeft: 30, savedAt: now));
      await store.clear();
      expect(prefs.getKeys(), {'flutter.theme_mode'});
    });

    test('bản lưu hỏng thì coi như không có nháp', () async {
      SharedPreferences.setMockInitialValues({'jlpt_draft_e1': '{"answers": 3}'});

      expect(await LocalJlptDraftStore().read('e1'), isNull);
    });
  });
}
