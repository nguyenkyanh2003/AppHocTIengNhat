import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/features/grammar/providers/grammar_provider.dart';
import 'package:apphoctiengnnhat/features/grammar/screens/grammar_detail_screen.dart';

final _client = MockClient((request) async => http.Response(
      jsonEncode({'data': {
        '_id': 'g1',
        'title': 'が (ga)',
        'structure': 'Danh từ + が',
        'meaning': 'Trợ từ chỉ chủ ngữ',
        'usage': 'Đánh dấu chủ ngữ',
        'level': 'N5',
        'examples': [
          {'sentence': '誰が来ましたか。', 'meaning': 'Ai đã đến?'},
        ],
        'lesson_id': {'_id': 'l1', 'title': 'Tự giới thiệu', 'level': 'N5'},
      }}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ));

void main() {
  Future<void> pumpDetail(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await http.runWithClient(() async {
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => GrammarProvider(),
        child: MaterialApp.router(
          routerConfig: GoRouter(routes: [
            GoRoute(path: '/', builder: (_, __) => const GrammarDetailScreen(grammarId: 'g1')),
            GoRoute(path: '/grammar/practice', builder: (_, state) => Text('Luyện ${state.uri.queryParameters['level']}')),
            GoRoute(path: '/lessons/:id', builder: (_, state) => Text('Bài ${state.pathParameters['id']}')),
          ]),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }, () => _client);
  }

  testWidgets('mở được ngữ pháp có ví dụ dạng object: câu và nghĩa tách dòng, có nút đọc; các khối chiếm hết bề rộng',
      (tester) async {
    await pumpDetail(tester);

    expect(find.text('Không tìm thấy ngữ pháp'), findsNothing);
    expect(find.text('誰が来ましたか。'), findsOneWidget);
    expect(find.text('Ai đã đến?'), findsOneWidget);
    expect(find.byTooltip('Nghe câu ví dụ'), findsOneWidget);
    expect(find.textContaining('Pattern'), findsNothing, reason: 'nhãn tiếng Việt: Mẫu câu');
    expect(find.text('Lượt xem'), findsNothing);
    expect(find.bySemanticsLabel('Mẫu câu: Danh từ + が'), findsOneWidget);

    double panelWidthAround(String text) => tester
        .getSize(find.ancestor(of: find.text(text), matching: find.byType(Container)).first)
        .width;
    expect(panelWidthAround('Trợ từ chỉ chủ ngữ'), greaterThan(400), reason: 'khối nội dung');
  });

  testWidgets('cuối bài dẫn sang bài đầu tiên dạy mẫu và sang luyện điền mẫu cùng cấp', (tester) async {
    await pumpDetail(tester);

    await tester.tap(find.text('Tự giới thiệu'));
    await tester.pumpAndSettle();
    expect(find.text('Bài l1'), findsOneWidget);

    GoRouter.of(tester.element(find.text('Bài l1'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luyện điền mẫu N5'));
    await tester.pumpAndSettle();
    expect(find.text('Luyện N5'), findsOneWidget);
  });
}
