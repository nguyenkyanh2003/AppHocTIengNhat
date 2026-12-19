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
import 'package:apphoctiengnnhat/features/grammar/screens/grammar_list_screen.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_controls.dart';

const _patterns = [('〜てください', 'N5'), ('〜ながら', 'N4')];

/// Server giả lọc đúng như thật: cấp độ và từ khoá cùng có hiệu lực.
http.Client _client(List<Map<String, String>> queries) => MockClient((request) async {
      final query = request.url.queryParameters;
      if (request.url.path.endsWith('/grammar')) queries.add(query);
      final rows = [
        for (final (title, level) in _patterns)
          if ((query['level'] ?? level) == level && title.contains(query['search'] ?? ''))
            {'_id': title, 'title': title, 'structure': title, 'meaning': 'Nghĩa $level', 'level': level, 'examples': []},
      ];
      return http.Response.bytes(
          utf8.encode(jsonEncode({'data': rows, 'page': 1, 'limit': 20, 'total': rows.length, 'totalPages': 1})), 200,
          headers: const {'content-type': 'application/json; charset=utf-8'});
    });

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: createAppProviders(),
      child: MaterialApp(theme: AppTheme.lightTheme, home: const GrammarListScreen()),
    ));
    await tester.pumpAndSettle();
  }

  Finder tab(String label) =>
      find.descendant(of: find.byType(CozySegmentTabs<String?>), matching: find.text(label));

  testWidgets('từ khoá và cấp độ lọc cùng lúc; cấp đang chọn không có thì mời tìm ở mọi cấp', (tester) async {
    final queries = <Map<String, String>>[];
    await http.runWithClient(() async {
      await open(tester);
      expect(find.text('〜てください'), findsWidgets);
      expect(find.text('Luyện điền mẫu N5'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'ながら');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect((queries.last['level'], queries.last['search']), ('N5', 'ながら'));
      expect(find.text('Không có mẫu N5 nào khớp "ながら"'), findsOneWidget);

      await tester.tap(find.text('Tìm ở mọi cấp'));
      await tester.pumpAndSettle();
      expect((queries.last['level'], queries.last['search']), (null, 'ながら'));
      expect(find.text('〜ながら'), findsWidgets);

      await tester.tap(tab('N4'));
      await tester.pumpAndSettle();
      expect((queries.last['level'], queries.last['search']), ('N4', 'ながら'));
      expect(find.text('〜ながら'), findsWidgets);
    }, () => _client(queries));
  });

  testWidgets('cấp chưa có mẫu nào: nói rõ, không mời luyện điền', (tester) async {
    await http.runWithClient(() async {
      await open(tester);
      await tester.tap(tab('N1'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có ngữ pháp N1'), findsOneWidget);
      expect(find.text('Luyện điền mẫu N1'), findsNothing);

      await tester.tap(find.text('Xem mọi cấp'));
      await tester.pumpAndSettle();
      expect(find.text('〜ながら'), findsWidgets);
    }, () => _client([]));
  });
}
