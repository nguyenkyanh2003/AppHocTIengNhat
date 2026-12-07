import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/hanviet/models/hanviet.dart';
import 'package:apphoctiengnnhat/features/hanviet/widgets/hanviet_question_view.dart';

const _question = HanvietQuestion(
  id: 'q1',
  word: '勉強',
  reading: 'べんきょう',
  hanviet: 'MIỄN CƯỜNG',
  isTrap: true,
  choices: ['gượng ép', 'việc học', 'sức mạnh', 'khuyến khích'],
  answer: 1,
  explanation: 'Không phải “miễn cưỡng” mà là “học”.',
);

Widget _host(int? picked) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: HanvietQuestionView(question: _question, picked: picked, onPick: (_) {}),
        ),
      ),
    );

void main() {
  testWidgets('chưa trả lời: cách đọc còn giấu, chưa có nút nghe', (tester) async {
    await tester.pumpWidget(_host(null));
    expect(find.text('べんきょう'), findsNothing);
    expect(find.byTooltip('Nghe phát âm'), findsNothing,
        reason: 'nghe trước là lộ cách đọc, mất câu hỏi');
  });

  testWidgets('trả lời xong: lộ cách đọc kèm nút nghe', (tester) async {
    await tester.pumpWidget(_host(0));
    expect(find.text('べんきょう'), findsOneWidget);
    expect(find.byTooltip('Nghe phát âm'), findsOneWidget);
  });
}
