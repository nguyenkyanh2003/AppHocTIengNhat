import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/srs/models/srs_progress.dart';
import 'package:apphoctiengnnhat/features/srs/widgets/srs_answer_bar.dart';

SrsProgress _progress(int box) => SrsProgress(
      id: 'p1',
      itemId: 'v1',
      itemType: SrsProgress.itemTypeVocabulary,
      box: box,
      nextReview: DateTime.utc(2026, 12, 6),
      streak: 0,
    );

Widget _bar(SrsProgress progress) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SrsAnswerBar(
          progress: progress,
          revealed: true,
          unavailable: false,
          busy: false,
          onReveal: () {},
          onAnswer: (_) {},
          onSkip: () {},
          onRemove: () {},
        ),
      ),
    );

void main() {
  group('khoảng ôn báo trước', () {
    test('"Nhớ" lên một hộp, "Chưa nhớ" về hộp 1', () {
      expect(_progress(1).daysIfRemembered, 3);
      expect(_progress(2).daysIfRemembered, 7);
      expect(_progress(3).daysIfRemembered, 14);
      expect(_progress(4).daysIfRemembered, 30);
      expect(_progress(2).daysIfForgotten, 1);
    });

    test('hộp cuối vẫn ở hộp cuối, hộp lạ từ server không làm vỡ', () {
      expect(_progress(5).daysIfRemembered, 30);
      expect(_progress(0).daysIfRemembered, 3, reason: 'hộp < 1 coi như hộp 1');
      expect(_progress(9).daysIfRemembered, 30, reason: 'hộp > 5 coi như hộp 5');
    });

    test('nhãn đọc tự nhiên: 1 ngày là "ngày mai"', () {
      expect(srsIntervalLabel(1), 'ngày mai');
      expect(srsIntervalLabel(7), 'sau 7 ngày');
    });

    // Bảng ngày là bản sao của backend: lệch nhau thì nút in sai lịch thật.
    test('bảng ngày khớp BOX_INTERVAL_IN_DAYS của backend', () {
      final source = File('../BackEnd/src/modules/srs/srs-scheduling.js').readAsStringSync();
      final table = RegExp(r'BOX_INTERVAL_IN_DAYS = Object\.freeze\(\{([^}]*)\}\)').firstMatch(source);
      expect(table, isNotNull, reason: 'không tìm thấy bảng ngày trong srs-scheduling.js');
      final backend = {
        for (final m in RegExp(r'(\d+):\s*(\d+)').allMatches(table!.group(1)!))
          int.parse(m.group(1)!): int.parse(m.group(2)!),
      };
      expect(SrsProgress.intervalDaysByBox, backend);
    });
  });

  testWidgets('nút chấm in sẵn khi nào gặp lại thẻ', (tester) async {
    await tester.pumpWidget(_bar(_progress(2)));
    expect(find.text('Nhớ'), findsOneWidget);
    expect(find.text('Chưa nhớ'), findsOneWidget);
    expect(find.text('sau 7 ngày'), findsOneWidget);
    expect(find.text('ngày mai'), findsOneWidget);
  });

  testWidgets('chưa lật thẻ thì chưa nói tới lịch', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SrsAnswerBar(
          progress: _progress(2),
          revealed: false,
          unavailable: false,
          busy: false,
          onReveal: () {},
          onAnswer: (_) {},
          onSkip: () {},
          onRemove: () {},
        ),
      ),
    ));
    expect(find.text('sau 7 ngày'), findsNothing);
    expect(find.text('Lật thẻ'), findsOneWidget);
  });
}
