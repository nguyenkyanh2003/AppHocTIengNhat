import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/app_providers.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/exercise/screens/exercise_list_screen.dart';
import 'package:apphoctiengnnhat/features/exercise/widgets/exercise_filters.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_controls.dart';

Map<String, dynamic> _exercise(String title, String level, String type) =>
    {'_id': title, 'title': title, 'level': level, 'type': type, 'question_count': 5};

/// N5, N4 có một bài từ vựng và một bài ngữ pháp; riêng N5 có thêm bài Kanji.
http.Client _client() => MockClient((request) async {
      final level = request.url.pathSegments.last;
      final rows = ['N5', 'N4'].contains(level)
          ? [
              _exercise('Từ $level', level, 'Từ vựng'),
              _exercise('Mẫu câu $level', level, 'Ngữ pháp'),
              if (level == 'N5') _exercise('Chữ $level', level, 'Kanji'),
            ]
          : const <Object>[];
      return http.Response.bytes(utf8.encode(jsonEncode({'data': rows, 'total': rows.length})), 200,
          headers: const {'content-type': 'application/json; charset=utf-8'});
    });

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('chọn cấp độ rồi chọn loại bài thì cả hai cùng có hiệu lực', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await tester.pumpWidget(MultiProvider(
        providers: createAppProviders(),
        child: MaterialApp(theme: AppTheme.lightTheme, home: const ExerciseListScreen()),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Từ N5'), findsOneWidget);
      expect(find.text('Mẫu câu N4'), findsOneWidget);

      // Cấp và loại chưa có bài nào thì không có nút lọc dẫn tới màn trống.
      final levelTabs = find.byType(CozySegmentTabs<String>);
      expect(find.descendant(of: levelTabs, matching: find.text('N5')), findsOneWidget);
      expect(find.descendant(of: levelTabs, matching: find.text('N1')), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Tổng hợp'), findsNothing);

      await tester.tap(find.descendant(of: find.byType(CozySegmentTabs<String>), matching: find.text('N4')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Từ vựng'));
      await tester.pumpAndSettle();

      expect(find.text('Từ N4'), findsOneWidget);
      for (final other in ['Từ N5', 'Mẫu câu N4', 'Mẫu câu N5']) {
        expect(find.text(other), findsNothing);
      }
      expect(tester.widget<ExerciseFilters>(find.byType(ExerciseFilters)).selectedLevel, 'N4',
          reason: 'chọn loại bài không được bỏ cấp độ đã chọn');

      await tester.tap(find.widgetWithText(ChoiceChip, 'Kanji'));
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy bài tập phù hợp'), findsOneWidget);
      await tester.tap(find.text('Bỏ lọc, xem mọi bài tập'));
      await tester.pumpAndSettle();
      expect(find.text('Từ N5'), findsOneWidget);
    }, _client);
  });
}
