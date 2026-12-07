import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/study/study_recap_card.dart';

Widget _host(Widget child, {ThemeData? theme}) => MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('gói lại bài: việc làm được, các từ và chữ Hán vừa gặp', (tester) async {
    await tester.pumpWidget(_host(const StudyRecapCard(
      goals: ['Hỏi đường tới nhà ga'],
      words: ['駅 · nhà ga', '電車 · tàu điện'],
      kanji: ['駅', '電'],
    )));

    expect(find.text('Bài này có gì'), findsOneWidget);
    expect(find.text('Hỏi đường tới nhà ga'), findsOneWidget);
    expect(find.text('駅 · nhà ga'), findsOneWidget);
    expect(find.text('駅  電'), findsOneWidget);
  });

  testWidgets('bài nhiều từ chỉ hiện vài từ đầu và đếm phần còn lại', (tester) async {
    await tester.pumpWidget(_host(StudyRecapCard(
      words: [for (var i = 1; i <= 9; i++) 'từ $i'],
    )));

    expect(find.text('từ 6'), findsOneWidget);
    expect(find.text('từ 7'), findsNothing);
    expect(find.text('+3 từ'), findsOneWidget);
  });

  testWidgets('bài không có gì để tóm thì không dựng khung rỗng', (tester) async {
    await tester.pumpWidget(_host(const StudyRecapCard()));
    expect(find.text('Bài này có gì'), findsNothing);
  });

  testWidgets('rộng 320, chữ gấp đôi, chế độ tối: không tràn', (tester) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(size: Size(320, 1600), textScaler: TextScaler.linear(2)),
      child: _host(
        const StudyRecapCard(
          goals: ['Hỏi đường tới nhà ga và mua vé tàu ở quầy'],
          words: ['駅 · nhà ga', '切符 · vé tàu', '電車 · tàu điện'],
          kanji: ['駅', '電', '車'],
        ),
        theme: AppTheme.darkTheme,
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}
