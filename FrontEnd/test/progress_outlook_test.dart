import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/progress/models/dashboard.dart';
import 'package:apphoctiengnnhat/features/progress/models/progress_outlook.dart';
import 'package:apphoctiengnnhat/features/progress/widgets/progress_forecast_card.dart';
import 'package:apphoctiengnnhat/features/progress/widgets/progress_jlpt_card.dart';
import 'package:apphoctiengnnhat/features/progress/widgets/progress_week_xp_card.dart';

/// Dữ liệu đúng dạng `GET /progress/dashboard/stats` gửi về.
final _statsJson = {
  'vocabulary_learned': 142,
  'week_xp': {
    'goal_xp': 20,
    'days': [
      for (final (day, xp) in [(1, 22), (2, 20), (3, 14), (4, 20), (5, 26), (6, 20), (7, 8)])
        {'date': '2026-12-0$day', 'xp': xp, 'reached': xp >= 20},
    ],
  },
  'review_forecast': {
    'next_24h': 10,
    'days': [
      for (final (day, count) in [(7, 14), (8, 9), (9, 11), (10, 6), (11, 15), (12, 8), (13, 5)])
        {'date': '2026-12-${day.toString().padLeft(2, '0')}', 'count': count},
    ],
  },
  'latest_jlpt': {
    'exam_id': 'e1',
    'title': 'Đề thử N5',
    'level': 'N5',
    'taken_at': '2026-12-02T08:00:00.000Z',
    'total_score': 108,
    'max_score': 180,
    'pass_mark': 80,
    'passed': true,
    'complete': true,
    'parts': [
      {'key': 'language_reading', 'label': 'Kiến thức ngôn ngữ · Đọc hiểu', 'score': 72, 'max': 120, 'min': 38,
        'available': true, 'reached_min': true},
      {'key': 'listening', 'label': 'Nghe hiểu', 'score': 36, 'max': 60, 'min': 19, 'available': true,
        'reached_min': true},
    ],
  },
};

Future<void> _show(WidgetTester tester, Widget child, {double width = 390, double textScale = 1}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (context, _) =>
          Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child)),
    ),
    GoRoute(path: '/jlpt', builder: (context, _) => const Scaffold(body: Text('danh sách đề'))),
  ]);
  await tester.pumpWidget(MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router));
  await tester.pumpAndSettle();
}

void main() {
  final stats = DashboardStats.fromJson(_statsJson);

  test('đọc ba khối "nhìn tới"; server cũ không gửi thì để trống chứ không lỗi', () {
    expect(stats.weekXp!.total, 130);
    expect(stats.weekXp!.reachedDays, 5);
    expect(stats.weekXp!.goalXp, 20);
    expect(stats.reviewForecast!.total, 68);
    expect(stats.latestJlpt!.parts, hasLength(2));
    expect(stats.latestJlpt!.passMark, 80);

    final old = DashboardStats.fromJson({'vocabulary_learned': 3});
    expect(old.weekXp, isNull);
    expect(old.reviewForecast, isNull);
    expect(old.latestJlpt, isNull);
  });

  test('gợi ý san tải chỉ ra ngày nặng nhất và ngày nên ôn bớt trước đó', () {
    // 7/12/2026 là thứ Hai: ngày nặng nhất 11/12 là thứ Sáu.
    expect(ReviewForecastCard.advice(stats.reviewForecast!), 'Thứ Sáu nặng nhất. Ôn thêm vài thẻ hôm thứ Năm cho nhẹ.');

    ReviewForecast of(List<int> counts) => ReviewForecast(days: [
          for (final (index, count) in counts.indexed) ForecastDay(date: DateTime(2026, 12, 7 + index), count: count),
        ]);
    expect(ReviewForecastCard.advice(of([0, 0, 0])), 'Bảy ngày tới chưa có thẻ nào đến hạn.');
    expect(ReviewForecastCard.advice(of([9, 3, 1])), startsWith('Hôm nay nhiều thẻ nhất'));
    expect(ReviewForecastCard.advice(of([2, 7, 1])), 'Thứ Ba nặng nhất. Ôn thêm vài thẻ hôm nay cho nhẹ.');
  });

  testWidgets('cột XP: tổng tuần, số ngày đạt mục tiêu, vạch mục tiêu; chạm cột để xem số của ngày đó', (tester) async {
    await _show(tester, WeekXpCard(week: stats.weekXp!));

    expect(find.text('5/7 ngày đạt mục tiêu'), findsOneWidget);
    expect(find.textContaining('130', findRichText: true), findsOneWidget);
    expect(find.text('mục tiêu 20'), findsOneWidget);
    expect(find.text('Nay'), findsOneWidget);
    expect(find.text('8'), findsOneWidget, reason: 'mặc định hiện số của hôm nay');
    expect(find.bySemanticsLabel(RegExp(r'^XP theo ngày: T3 22, .*hôm nay 8\. Mục tiêu 20 XP mỗi ngày$')),
        findsOneWidget);

    // Chạm vào cột ngay phía trên nhãn T7 (thứ Bảy 5/12).
    await tester.tapAt(tester.getCenter(find.text('T7')) - const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(find.text('26'), findsOneWidget);
    expect(find.text('8'), findsNothing);
  });

  testWidgets('đề thử gần nhất: tổng, điểm cần đạt, từng phần với điểm sàn; chạm để mở danh sách đề', (tester) async {
    await _show(tester, LatestJlptCard(result: stats.latestJlpt));

    expect(find.text('Đề thử N5 gần nhất · 2/12'), findsOneWidget);
    expect(find.text('Đỗ'), findsOneWidget);
    expect(find.textContaining('/ 180 · cần 80', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Nghe hiểu 36 trên 60, điểm sàn 19')), findsOneWidget);

    await tester.tap(find.text('Đỗ'));
    await tester.pumpAndSettle();
    expect(find.text('danh sách đề'), findsOneWidget);
  });

  testWidgets('chưa thi đề nào thì mời chọn một đề thử', (tester) async {
    await _show(tester, const LatestJlptCard(result: null));

    await tester.tap(find.text('Chọn đề thử'));
    await tester.pumpAndSettle();
    expect(find.text('danh sách đề'), findsOneWidget);
  });

  testWidgets('ba khối không tràn ở bề rộng 320 khi chữ phóng to gấp đôi', (tester) async {
    await _show(
      tester,
      Column(children: [
        WeekXpCard(week: stats.weekXp!),
        ReviewForecastCard(forecast: stats.reviewForecast!),
        LatestJlptCard(result: stats.latestJlpt),
      ]),
      width: 320,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
