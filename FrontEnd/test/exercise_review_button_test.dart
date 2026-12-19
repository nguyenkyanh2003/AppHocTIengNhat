import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/features/exercise/models/exercise.dart';
import 'package:apphoctiengnnhat/features/exercise/providers/exercise_provider.dart';
import 'package:apphoctiengnnhat/features/exercise/screens/exercise_result_screen.dart';
import 'package:apphoctiengnnhat/features/exercise/services/exercise_service.dart';

const _exercise = Exercise(
  id: 'e1',
  title: 'Bài tập 1',
  type: 'Từ vựng',
  level: 'N5',
  questions: [
    Question(id: 'q1', content: '「水」 nghĩa là gì?', answers: [Answer(id: 'a1', content: 'Nước', isCorrect: true)]),
    Question(id: 'q2', content: '「火」 nghĩa là gì?', answers: [Answer(id: 'a2', content: 'Lửa', isCorrect: true)]),
    Question(id: 'q3', content: '「木」 nghĩa là gì?', answers: [Answer(id: 'a3', content: 'Cây', isCorrect: true)]),
  ],
);

class _Service extends ExerciseService {
  _Service({this.exercise = _exercise, this.added = 2});

  final Exercise? exercise;
  final int added;
  Object? failure;
  int calls = 0;

  @override
  Future<ExerciseResult> result(String id) async => ExerciseResult(
        id: id,
        exerciseId: exercise?.id ?? '',
        score: 33,
        correctAnswers: 1,
        totalQuestions: 3,
        timeSpent: 42,
        passed: false,
        createdAt: DateTime(2026, 12, 19),
        answers: const [UserAnswer(questionId: 'q1', answerId: 'a1', isCorrect: true, correctAnswerId: 'a1')],
        exercise: exercise,
      );

  @override
  Future<int> addMissedToReview(String resultId) async {
    calls++;
    if (failure case final failure?) throw failure;
    return added;
  }
}

Future<void> _pump(WidgetTester tester, _Service service) async {
  tester.view.physicalSize = const Size(400, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ChangeNotifierProvider(
    create: (_) => ExerciseProvider(service: service),
    child: MaterialApp(theme: AppTheme.lightTheme, home: const ExerciseResultScreen(resultId: 'r1')),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('một bấm đưa các câu chưa đúng (cả câu bỏ trống) vào lịch ôn, rồi nói khi nào gặp lại', (tester) async {
    final service = _Service();
    await _pump(tester, service);

    await tester.tap(find.text('Đưa 2 câu sai vào lịch ôn'));
    await tester.pumpAndSettle();

    expect(service.calls, 1);
    expect(find.text('Đã thêm 2 câu vào lịch ôn. Gặp lại từ ngày mai.'), findsOneWidget);
    expect(find.text('Đưa 2 câu sai vào lịch ôn'), findsNothing);
  });

  testWidgets('các câu đã có thẻ từ trước: nói đúng như vậy, không báo "đã thêm 0 câu"', (tester) async {
    await _pump(tester, _Service(added: 0));

    await tester.tap(find.text('Đưa 2 câu sai vào lịch ôn'));
    await tester.pumpAndSettle();

    expect(find.text('Các câu này đã có trong lịch ôn.'), findsOneWidget);
  });

  testWidgets('lỗi thì báo và bấm lại được', (tester) async {
    final service = _Service()..failure = NetworkException('Không kết nối được máy chủ.');
    await _pump(tester, service);

    await tester.tap(find.text('Đưa 2 câu sai vào lịch ôn'));
    await tester.pumpAndSettle();
    expect(find.text('Không kết nối được máy chủ.'), findsOneWidget);

    service.failure = null;
    await tester.tap(find.text('Đưa 2 câu sai vào lịch ôn'));
    await tester.pumpAndSettle();
    expect(find.text('Đã thêm 2 câu vào lịch ôn. Gặp lại từ ngày mai.'), findsOneWidget);
  });

  testWidgets('bài tập đã bị xoá thì không còn câu nào để ôn', (tester) async {
    await _pump(tester, _Service(exercise: null));

    expect(find.textContaining('lịch ôn'), findsNothing);
  });
}
