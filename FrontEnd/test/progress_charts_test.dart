import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/progress/models/dashboard.dart';
import 'package:apphoctiengnnhat/features/progress/widgets/progress_activity_chart.dart';

TimelineData _day(String date, int xp) => TimelineData(date: date, exercises: 0, lessons: 0, time: 0, xp: xp);

void main() {
  testWidgets('cột XP có trục ghi số và chỉ cột cao nhất ghi số trên đầu', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: ProgressActivityChart(
            timeline: [_day('2026-11-05', 40), _day('2026-11-03', 15)],
            period: 'week',
            now: DateTime(2026, 11, 5),
          ),
        ),
      ),
    ));

    // Trục: đỉnh, một nửa và 0.
    expect(find.text('20'), findsOneWidget);
    expect(find.text('0'), findsWidgets);
    // Số 40 hai lần: một ở đầu trục, một trên đầu cột cao nhất; cột 15 không ghi số.
    expect(find.text('40'), findsNWidgets(2));
    expect(find.text('15'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Biểu đồ XP theo thời gian: tổng 55 XP, cao nhất 40 XP')), findsOneWidget);
  });
}
