import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/jlpt/models/jlpt_models.dart';
import 'package:apphoctiengnnhat/features/jlpt/widgets/jlpt_result_sheet.dart';

JlptScorePart _part(String label, int? score, {int max = 60, int min = 19}) => JlptScorePart(
      key: label,
      label: label,
      score: score,
      max: max,
      min: min,
      available: score != null,
      reachedMin: score != null && score >= min,
    );

Future<void> _show(WidgetTester tester, JLPTSubmitResult result) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: JlptResultView(result: result, onClose: () {})),
  ));
}

void main() {
  testWidgets('đỗ: tổng trên 180, điểm đỗ và điểm sàn đọc được ngay dưới', (tester) async {
    await _show(
      tester,
      JLPTSubmitResult(
        totalScore: 120,
        passMark: 95,
        passed: true,
        duration: 60,
        parts: [_part('Kiến thức ngôn ngữ', 40), _part('Đọc hiểu', 40), _part('Nghe hiểu', 40)],
      ),
    );

    expect(find.bySemanticsLabel('Đạt, 120 trên 180 điểm, đỗ từ 95'), findsOneWidget);
    expect(find.text('Đỗ từ 95 điểm, mỗi phần từ 19 điểm.'), findsOneWidget);
    expect(find.bySemanticsLabel('Nghe hiểu: 40 trên 60, Qua điểm sàn 19'), findsOneWidget);
    expect(find.textContaining('dưới điểm sàn nên vẫn tính là trượt'), findsNothing);
    expect(find.textContaining('chưa có phần'), findsNothing);
  });

  testWidgets('đủ tổng mà liệt một phần: nói rõ phần nào kéo cả bài xuống', (tester) async {
    await _show(
      tester,
      JLPTSubmitResult(
        totalScore: 130,
        passMark: 95,
        passed: false,
        duration: 60,
        parts: [_part('Kiến thức ngôn ngữ', 60), _part('Đọc hiểu', 60), _part('Nghe hiểu', 10)],
      ),
    );

    expect(find.bySemanticsLabel('Chưa đạt, 130 trên 180 điểm, đỗ từ 95'), findsOneWidget);
    expect(
      find.text('Tổng đã đủ điểm đỗ, nhưng Nghe hiểu dưới điểm sàn nên vẫn tính là trượt.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Nghe hiểu: 10 trên 60, Dưới điểm sàn 19'), findsOneWidget);
  });

  testWidgets('đề thiếu phần Nghe: thang co lại và app không giả là kỳ thi thật', (tester) async {
    await _show(
      tester,
      JLPTSubmitResult(
        totalScore: 70,
        maxScore: 120,
        passMark: 54,
        complete: false,
        passed: true,
        duration: 60,
        parts: [_part('Kiến thức ngôn ngữ · Đọc hiểu', 70, max: 120, min: 38), _part('Nghe hiểu', null)],
      ),
    );

    expect(find.bySemanticsLabel('Đạt, 70 trên 120 điểm, đỗ từ 54'), findsOneWidget);
    expect(
      find.text('Đề này chưa có phần Nghe hiểu, nên điểm tính trên 120 và đỗ từ 54. '
          'Kỳ thi thật đủ các phần, trên thang 180.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Nghe hiểu: Đề không có phần này'), findsOneWidget);
    expect(find.text('Đỗ từ 54 điểm, mỗi phần từ 38 điểm.'), findsOneWidget);
  });
}
