import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/jlpt/models/jlpt_models.dart';
import 'package:apphoctiengnnhat/features/jlpt/providers/jlpt_exam_provider.dart';
import 'package:apphoctiengnnhat/features/jlpt/screens/jlpt_exam_screen.dart';
import 'package:apphoctiengnnhat/features/jlpt/services/jlpt_draft_store.dart';
import 'package:apphoctiengnnhat/features/jlpt/services/jlpt_service.dart';
import 'package:apphoctiengnnhat/features/streaks/providers/streak_provider.dart';

const _questions = [
  JLPTQuestion(mondai: 1, questionText: '毎朝【七時】に起きます。', choices: ['ななじ', 'なのじ', 'しじ', 'しちじ']),
  JLPTQuestion(mondai: 1, questionText: '今日は【天気】がいいですね。', choices: ['でんき', 'てんぎ', 'てんき', 'でんぎ']),
];

class _Service extends JLPTService {
  Map<String, int>? submitted;

  @override
  Future<JLPTExamDetail> detail(String id) async => JLPTExamDetail(
      id: id, title: 'Đề luyện tập JLPT N5 – Số 1', level: 'N5', timeLimit: 30, mojiGoi: _questions);

  @override
  Future<JLPTSubmitResult> submit(String id,
      {required String attemptId, required Map<String, int> answers, required int timeSpent}) async {
    submitted = answers;
    return const JLPTSubmitResult(totalScore: 60, passMark: 80, passed: false, duration: 30);
  }

  @override
  Future<List<JLPTQuestion>> solutions(String id) async => _questions;
}

Future<(JLPTExamProvider, MemoryJlptDraftStore, _Service)> _openExam(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final service = _Service();
  final drafts = MemoryJlptDraftStore();
  final exam = JLPTExamProvider(service: service, drafts: drafts);
  addTearDown(exam.dispose);
  final router = GoRouter(initialLocation: '/jlpt', routes: [
    GoRoute(path: '/jlpt', builder: (context, state) => const Scaffold(body: Text('Danh sách đề'))),
    GoRoute(path: '/exam', builder: (context, state) => const JLPTExamScreen(examId: 'x1', title: 'Đề thi JLPT')),
  ]);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: exam),
      ChangeNotifierProvider(create: (_) => StreakProvider()),
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  ));
  router.push('/exam');
  await tester.pumpAndSettle();
  return (exam, drafts, service);
}

void main() {
  testWidgets('hết giờ khi chưa chọn câu nào thì làm lại ngay, không gửi bài rỗng', (tester) async {
    final (exam, _, service) = await _openExam(tester);
    exam.clock.value = 1;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(exam.timeUp, isTrue);
    expect(exam.canAnswer, isFalse);
    await tester.tap(find.text('Làm lại từ đầu'));
    await tester.pumpAndSettle();
    expect(exam.canAnswer, isTrue);
    expect(service.submitted, isNull);
    await tester.tap(find.text('しちじ'));
    await tester.pump();
    expect(exam.answers, {'moji-0': 3});
  });

  testWidgets('tiêu đề là tên đề thật, không phải nhãn chung', (tester) async {
    await _openExam(tester);

    expect(find.text('Đề luyện tập JLPT N5 – Số 1'), findsOneWidget);
    expect(find.text('Đề thi JLPT'), findsNothing);
  });

  testWidgets('rời bài đang làm thì hỏi lại; tạm rời thì bài làm còn trong nháp', (tester) async {
    final (exam, drafts, _) = await _openExam(tester);
    await tester.tap(find.text('しちじ'));
    await tester.pump();

    await tester.tap(find.byTooltip('Rời bài thi'));
    await tester.pumpAndSettle();
    expect(find.text('Tạm rời bài thi?'), findsOneWidget);

    await tester.tap(find.text('Làm tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Danh sách đề'), findsNothing, reason: 'chọn làm tiếp thì vẫn ở phòng thi');

    await tester.tap(find.byTooltip('Rời bài thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tạm rời'));
    await tester.pumpAndSettle();

    expect(find.text('Danh sách đề'), findsOneWidget);
    expect(drafts.drafts['x1']?.answers, {'moji-0': 3});
    expect(exam.answers, {'moji-0': 3});
  });

  testWidgets('nộp khi còn câu bỏ trống thì hỏi lại; bảng số câu đếm đúng câu đã làm', (tester) async {
    final (_, _, service) = await _openExam(tester);
    await tester.tap(find.text('しちじ'));
    await tester.pump();

    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.text('1/2'));
    await tester.pumpAndSettle();
    expect(find.text('Đã làm 1/2 câu'), findsOneWidget);
    expect(find.bySemanticsLabel('Câu 2, chưa làm'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Câu 2, chưa làm'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nộp bài'));
    await tester.pumpAndSettle();
    expect(find.text('Còn câu chưa làm'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Nộp bài'));
    await tester.pumpAndSettle();

    expect(service.submitted, {'moji-0': 3});
  });
}
