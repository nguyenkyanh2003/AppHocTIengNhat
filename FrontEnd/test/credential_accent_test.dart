import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/auth/models/credential_format.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/auth/screens/change_password_screen.dart';
import 'package:apphoctiengnnhat/features/auth/screens/login_screen.dart';
import 'package:apphoctiengnnhat/features/auth/screens/register_screen.dart';
import 'package:apphoctiengnnhat/features/auth/widgets/reset_password_form.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: '/man', routes: [
    GoRoute(path: '/man', builder: (context, state) => screen),
    GoRoute(path: '/home', builder: (context, state) => const SizedBox()),
  ]);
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
      routerConfig: router,
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nhận ra chữ có dấu, cả đ và dấu gửi rời; ký hiệu thường không tính', () {
    for (final text in ['kỳ', 'đat', 'Ơi', 'ư', 'a\u0301']) {
      expect(CredentialFormat.hasAccent(text), isTrue, reason: text);
    }
    expect(CredentialFormat.hasAccent('M@t-kh4u ~!#%^'), isFalse);
  });

  test('tên đăng nhập mới: cùng quy tắc với registerBody ở backend', () {
    for (final name in ['abc', 'An.Nguyen_98', ' demo_hocvien ']) {
      expect(CredentialFormat.validateNewUsername(name), isNull, reason: name);
    }
    for (final name in ['kỳanh', 'đạt', 'ky anh', 'ky-anh', 'さくら']) {
      expect(CredentialFormat.validateNewUsername(name), contains('không dấu'), reason: name);
    }
    expect(CredentialFormat.validateNewUsername('  '), 'Vui lòng nhập tên đăng nhập');
    expect(CredentialFormat.validateNewUsername('ab'), contains('ít nhất 3'));
  });

  testWidgets('đăng ký: tên và mật khẩu có dấu bị báo ngay ở ô, không sang bước sau', (tester) async {
    await _pump(tester, const RegisterScreen());
    await tester.enterText(_field('Tên đăng nhập'), 'kỳanh');
    await tester.enterText(_field('Họ và Tên'), 'Kỳ Anh');
    await tester.enterText(_field('Email'), 'moi@example.com');
    await tester.enterText(_field('Mật khẩu'), 'mậtkhẩu123');
    await tester.enterText(_field('Xác nhận mật khẩu'), 'mậtkhẩu123');
    await tester.ensureVisible(find.text('Tiếp tục'));
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();

    expect(find.text('Chỉ dùng chữ không dấu, số, dấu chấm và gạch dưới'), findsOneWidget);
    expect(find.text(CredentialFormat.passwordAccentError), findsOneWidget);
    expect(find.text('Bắt đầu từ N5'), findsNothing);
  });

  testWidgets('đặt lại và đổi mật khẩu: mật khẩu mới có dấu bị chặn', (tester) async {
    String? submitted;
    await _pump(tester, Scaffold(
      body: ResetPasswordForm(isSubmitting: false, onSubmit: (password) async => submitted = password),
    ));
    await tester.enterText(_field('Mật khẩu mới'), 'mậtkhẩu123');
    await tester.enterText(_field('Nhập lại mật khẩu mới'), 'mậtkhẩu123');
    await tester.tap(find.text('Đặt lại mật khẩu'));
    await tester.pumpAndSettle();
    expect(find.text(CredentialFormat.passwordAccentError), findsOneWidget);
    expect(submitted, isNull);

    await _pump(tester, const ChangePasswordScreen());
    await tester.enterText(_field('Mật khẩu hiện tại'), 'mậtkhẩucũ');
    await tester.enterText(_field('Mật khẩu mới'), 'mậtkhẩu123');
    await tester.enterText(_field('Xác nhận mật khẩu mới'), 'mậtkhẩu123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đổi mật khẩu'));
    await tester.pumpAndSettle();
    expect(find.text(CredentialFormat.passwordAccentError), findsOneWidget,
        reason: 'chỉ ô mật khẩu mới bị chặn, ô mật khẩu hiện tại thì không');
  });

  testWidgets('đăng nhập: có dấu thì nhắc ngay khi gõ, hết dấu thì thôi, và vẫn gửi đi được', (tester) async {
    final sent = <Map<String, dynamic>>[];
    await http.runWithClient(() async {
      await _pump(tester, const LoginScreen());
      expect(find.textContaining('bộ gõ tiếng Việt'), findsNothing);

      await tester.enterText(_field('Tên đăng nhập'), 'kỳanh');
      await tester.enterText(_field('Mật khẩu'), 'mậtkhẩu');
      await tester.pumpAndSettle();
      expect(find.text('Tên đang có dấu, kiểm tra lại bộ gõ tiếng Việt'), findsOneWidget);
      expect(find.text('Mật khẩu đang có dấu, kiểm tra lại bộ gõ tiếng Việt'), findsOneWidget);

      await tester.ensureVisible(find.text('Vào học'));
      await tester.tap(find.text('Vào học'));
      await tester.pumpAndSettle();

      await tester.enterText(_field('Tên đăng nhập'), 'kyanh');
      await tester.pumpAndSettle();
      expect(find.textContaining('bộ gõ tiếng Việt'), findsNothing);
    }, () => MockClient((request) async {
      if (request.url.path == '/api/users/login') {
        sent.add(jsonDecode(request.body) as Map<String, dynamic>);
      }
      return http.Response(jsonEncode({'message': 'Tên đăng nhập hoặc mật khẩu không đúng.'}), 401,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }));

    expect(sent.single, containsPair('username', 'kỳanh'));
    expect(sent.single, containsPair('password', 'mậtkhẩu'));
  });
}
