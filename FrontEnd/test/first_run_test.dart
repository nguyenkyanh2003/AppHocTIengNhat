import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/app_providers.dart';
import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/auth/screens/login_screen.dart';
import 'package:apphoctiengnnhat/features/auth/screens/register_screen.dart';
import 'package:apphoctiengnnhat/shared/widgets/count_up_text.dart';
import 'package:apphoctiengnnhat/shared/widgets/yuzu_mascot.dart';

/// Ghi lại thân request đăng ký để xem trình độ có được gửi lên không.
class _Backend {
  final registrations = <Map<String, dynamic>>[];

  http.Client get client => MockClient((request) async {
        if (request.method == 'POST' && request.url.path.endsWith('/register')) {
          registrations
              .add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(
            jsonEncode({
              'data': {'_id': 'u1', 'TenDangNhap': 'hocvien'},
            }),
            201,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(jsonEncode(const {'data': {}}), 200,
            headers: const {'content-type': 'application/json; charset=utf-8'});
      });
}

Widget _app(Widget screen) => MultiProvider(
      providers: createAppProviders(),
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('vi', 'VN')],
        locale: const Locale('vi', 'VN'),
        routerConfig: GoRouter(routes: [
          GoRoute(path: '/', builder: (context, state) => screen),
          GoRoute(
              path: '/login',
              builder: (context, state) => const Scaffold(body: Text('Màn đăng nhập'))),
        ]),
      ),
    );

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Tên người dùng'), 'hocvien');
  await tester.enterText(find.widgetWithText(TextFormField, 'Họ và Tên'), 'Nguyễn A');
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'a@example.com');
  await tester.enterText(find.widgetWithText(TextFormField, 'Mật khẩu'), 'matkhau123');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Xác nhận mật khẩu'), 'matkhau123');
  await tester.pump();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('màn đăng nhập mang nhận diện của app, không phải quầng bóng chung chung',
      (tester) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(YuzuMascot), findsOneWidget);
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
  });

  testWidgets('đăng ký hỏi trình độ và gửi đúng mức đã chọn lên server',
      (tester) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = _Backend();

    await http.runWithClient(() async {
      await tester.pumpWidget(_app(const RegisterScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(YuzuMascot), findsOneWidget);
      expect(find.text('Trình độ hiện tại'), findsOneWidget);

      await _fill(tester);
      await tester.ensureVisible(find.text('N3'));
      await tester.tap(find.text('N3'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Đăng ký'));
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng ký'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }, () => backend.client);

    expect(backend.registrations, hasLength(1));
    expect(backend.registrations.single['trinhDo'], 'N3',
        reason: 'API đăng ký nhận trình độ từ trước; màn đăng ký phải gửi nó');
  });

  testWidgets('mặc định là N5 nên không ai bị chặn ở câu hỏi trình độ',
      (tester) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = _Backend();

    await http.runWithClient(() async {
      await tester.pumpWidget(_app(const RegisterScreen()));
      await tester.pumpAndSettle();
      await _fill(tester);
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Đăng ký'));
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng ký'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }, () => backend.client);

    expect(backend.registrations.single['trinhDo'], 'N5');
  });

  group('số XP chạy lên', () {
    testWidgets('chạy từ 0 tới giá trị thật rồi dừng', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: Center(child: CountUpText(value: 30, prefix: '+'))),
      ));

      expect(find.text('+0'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('+30'), findsOneWidget);
    });

    testWidgets('tắt chuyển động thì hiện luôn số cuối', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
              body: Center(child: CountUpText(value: 30, prefix: '+'))),
        ),
      ));

      expect(find.text('+30'), findsOneWidget);
      expect(find.text('+0'), findsNothing);
    });

    testWidgets('trình đọc màn hình đọc số cuối, không đọc từng bước đếm',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Center(child: CountUpText(value: 30, prefix: '+', suffix: ' XP'))),
      ));

      expect(find.bySemanticsLabel('+30 XP'), findsOneWidget);
      await tester.pumpAndSettle();
      semantics.dispose();
    });
  });
}
