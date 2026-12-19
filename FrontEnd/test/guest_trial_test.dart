import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/features/kana/models/kana.dart';
import 'package:apphoctiengnnhat/main.dart';

/// Học thử trên **app thật** (router, provider, theme): từ màn đăng nhập vào bảng
/// chữ cái, luyện một câu, rồi sang đăng ký — không gọi API nào.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => call.method == 'readAll' ? <String, String>{} : null,
    );
  });

  testWidgets('khách học thử bảng chữ cái rồi sang đăng ký, không có menu chính và không gọi API', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <String>[];

    await http.runWithClient(() async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Vào học'), findsOneWidget);
      requests.clear();

      await tester.tap(find.text('Học thử bảng chữ cái, chưa cần tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Luyện hàng あ'), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing, reason: 'mọi lối trong menu đều cần tài khoản');

      await tester.tap(find.text('Luyện hàng あ'));
      await tester.pumpAndSettle();
      final shown = find.byWidgetPredicate((widget) => widget is Text && widget.semanticsLabel?.startsWith('Chữ ') == true);
      final romaji = allKana.firstWhere((kana) => kana.hiragana == tester.widget<Text>(shown).data).romaji;
      await tester.tap(find.text(romaji));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Rời phiên luyện'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tạo tài khoản miễn phí'));
      await tester.pumpAndSettle();
      expect(find.text('Tạo tài khoản'), findsOneWidget);

      // Quay lại từng bước về đúng màn đăng nhập ban đầu.
      await tester.tap(find.byTooltip('Quay lại').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      expect(find.text('Vào học'), findsOneWidget);
      final context = tester.element(find.text('Vào học'));
      expect(GoRouterState.of(context).uri.toString(), '/login?from=%2Fhome');
    }, () => MockClient((request) async {
          requests.add(request.url.path);
          return http.Response('{}', 401);
        }));

    expect(requests, isEmpty);
  });
}
