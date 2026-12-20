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

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/app/theme/snack_bar_sizing.dart';
import 'package:apphoctiengnnhat/features/auth/models/email_format.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/auth/screens/register_screen.dart';
import 'package:apphoctiengnnhat/features/auth/widgets/form_error_box.dart';

const _usernameTaken = 'Tên này đã có người dùng, hãy chọn tên khác';
const _emailTaken = 'Email này đã có tài khoản, hãy đăng nhập hoặc dùng email khác';

http.Response _json(Object body, [int status = 200]) => http.Response(jsonEncode(body), status,
    headers: const {'content-type': 'application/json; charset=utf-8'});

/// Server giả: `trung` và `trung@example.com` đã có người dùng.
class _Server {
  final paths = <String>[];
  bool offline = false;

  http.Client get client => MockClient((request) async {
        paths.add(request.url.path);
        if (offline) throw http.ClientException('mất mạng');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path.endsWith('/register/check')) {
          return _json({
            'data': {
              'username_taken': body['username'] == 'trung',
              'email_taken': body['email'] == 'trung@example.com',
            },
          });
        }
        return _json({'message': 'Máy chủ đang bận, thử lại sau.'}, 500);
      });
}

Future<void> _pump(WidgetTester tester, {Size size = const Size(500, 1600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ChangeNotifierProvider(
    create: (_) => AuthProvider(),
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
      routerConfig: GoRouter(routes: [GoRoute(path: '/', builder: (context, state) => const RegisterScreen())]),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _fill(WidgetTester tester, {String username = 'hocvien', String email = 'a@example.com'}) async {
  await tester.enterText(_field('Tên đăng nhập'), username);
  await tester.enterText(_field('Họ và Tên'), 'Nguyễn A');
  await tester.enterText(_field('Email'), email);
  await tester.enterText(_field('Mật khẩu'), 'matkhau123');
  await tester.enterText(_field('Xác nhận mật khẩu'), 'matkhau123');
}

Future<void> _next(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Tiếp tục'));
  await tester.tap(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('tên và email đã có người dùng báo ngay dưới ô ở bước 1, đổi xong mới sang bước 2', (tester) async {
    final server = _Server();
    await http.runWithClient(() async {
      await _pump(tester);
      await _fill(tester, username: 'trung', email: 'Trung@Example.com');
      await _next(tester);

      expect(find.text('1/2'), findsOneWidget);
      expect(find.text(_usernameTaken), findsOneWidget);
      expect(find.text(_emailTaken), findsOneWidget);

      await tester.enterText(_field('Tên đăng nhập'), 'hocvien');
      await tester.enterText(_field('Email'), 'a@example.com');
      await _next(tester);
      expect(find.text('2/2'), findsOneWidget);
    }, () => server.client);

    expect(server.paths, ['/api/users/register/check', '/api/users/register/check'],
        reason: 'bước 1 chỉ hỏi, chưa tạo tài khoản');
  });

  testWidgets('mất mạng ở bước 1: hộp lỗi hiện ngay trên nút, có mạng lại thì đi tiếp', (tester) async {
    final server = _Server()..offline = true;
    await http.runWithClient(() async {
      await _pump(tester);
      await _fill(tester);
      await _next(tester);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.byType(FormErrorBox), findsOneWidget);

      server.offline = false;
      await _next(tester);
      expect(find.text('2/2'), findsOneWidget);
      expect(find.byType(FormErrorBox), findsNothing);
    }, () => server.client);
  });

  testWidgets('rời ô nhập sai là báo liền, không đợi bấm nút; ô chưa chạm tới thì chưa báo', (tester) async {
    await _pump(tester);
    await tester.enterText(_field('Tên đăng nhập'), 'kỳanh');
    await tester.tap(_field('Email'));
    await tester.pumpAndSettle();

    expect(find.text('Chỉ dùng chữ không dấu, số, dấu chấm và gạch dưới'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsNothing);
  });

  testWidgets('họ tên toàn dấu cách bị chặn ở bước 1', (tester) async {
    final server = _Server();
    await http.runWithClient(() async {
      await _pump(tester);
      await _fill(tester);
      await tester.enterText(_field('Họ và Tên'), '   ');
      await _next(tester);
    }, () => server.client);
    expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);
    expect(server.paths, isEmpty);
  });

  testWidgets('màn thấp: bấm nút ở cuối thì cuộn lên ô sai đầu tiên', (tester) async {
    await _pump(tester, size: const Size(390, 480));
    await _next(tester);
    final error = find.text('Vui lòng nhập tên đăng nhập');
    expect(tester.getRect(error).top, greaterThan(0));
    expect(tester.getRect(error).bottom, lessThan(480));
  });

  testWidgets('tạo tài khoản hỏng ở bước 2: lỗi nằm trong trang, ngay trên nút', (tester) async {
    await http.runWithClient(() async {
      await _pump(tester);
      await _fill(tester);
      await _next(tester);
      await tester.tap(find.text('Bắt đầu từ N5'));
      await tester.pumpAndSettle();
    }, () => _Server().client);
    expect(find.descendant(of: find.byType(FormErrorBox), matching: find.byType(Text)), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  test('email gõ lúc quên tắt bộ gõ tiếng Việt có lời báo riêng', () {
    expect(EmailFormat.validate('đat@gmail.com'), contains('bộ gõ tiếng Việt'));
    expect(EmailFormat.validate('dat@gmail'), contains('không hợp lệ'));
    expect(EmailFormat.validate('lan+jp@gmail.com'), isNull);
  });

  for (final (screen, expected) in [(const Size(1280, 720), SnackBarSizing.width), (const Size(390, 720), 360.0)]) {
    testWidgets('thông báo nổi ở màn rộng ${screen.width.toInt()} nằm giữa, chữ 16', (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => SnackBarSizing(child: child!),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Đã lưu'))),
              child: const Text('Lưu'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      final box = tester.getRect(find
          .descendant(of: find.byType(SnackBar), matching: find.byType(Material))
          .first);
      expect(box.width, closeTo(expected, 1));
      expect(box.center.dx, closeTo(screen.width / 2, 1));
      final text = tester.widget<RichText>(
          find.descendant(of: find.text('Đã lưu'), matching: find.byType(RichText)));
      expect(text.text.style?.fontSize, 16);
    });
  }
}
