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
import 'package:apphoctiengnnhat/app/router/app_router.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/platform/in_app_browser.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/auth/screens/google_signup_screen.dart';
import 'package:apphoctiengnnhat/features/auth/screens/login_screen.dart';
import 'package:apphoctiengnnhat/features/auth/services/google_account_picker.dart';
import 'package:apphoctiengnnhat/features/auth/widgets/delete_account_dialog.dart';
import 'package:apphoctiengnnhat/features/auth/widgets/google_link_dialog.dart';
import 'package:apphoctiengnnhat/shared/models/user.dart';

const _button = 'Tiếp tục với Google';

/// Bảng chọn tài khoản giả; `answer` là token, `null` (đóng bảng) hoặc lỗi.
class _FakePicker extends GoogleAccountPicker {
  _FakePicker({this.configured = true});

  final bool configured;
  Object? answer = 'google-token';

  @override
  bool get isConfigured => configured;

  @override
  bool get usesGoogleButton => false;

  @override
  Future<String?> pick() async {
    if (answer case final ApiException error) throw error;
    return answer as String?;
  }
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: const {'content-type': 'application/json; charset=utf-8'});

/// Server giả: trả lời `/users/google` theo [reply], ghi lại mọi lần gọi.
class _Server {
  _Server(this.reply);

  final http.Response Function(Map<String, dynamic> body) reply;
  final bodies = <Map<String, dynamic>>[];

  http.Client get client => MockClient((request) async {
        if (!request.url.path.endsWith('/users/google')) return _json({'data': <Object>[], 'total': 0});
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        bodies.add(body);
        return reply(body);
      });
}

http.Response _signedIn() => _json({
      'data': {
        'status': 'signed_in',
        'user': {'_id': 'u-1', 'TenDangNhap': 'nguyenlan', 'Email': 'lan@example.com', 'password_set': false},
        'token': 'access',
        'refreshToken': 'refresh',
      },
    });

http.Response _needs(String status) => _json({
      'data': {'status': status, 'email': 'lan@example.com', 'name': 'Lan'},
    });

Future<AuthProvider> _pump(WidgetTester tester, {_FakePicker? picker, String location = '/login'}) async {
  tester.view.physicalSize = const Size(500, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthProvider(googlePicker: picker ?? _FakePicker());
  await auth.init();
  // Router thật; các test ở đây không đi tới trang sau đăng nhập.
  final router = AppRouter.create(auth);
  addTearDown(router.dispose);
  router.go(location);
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: auth,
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
  return auth;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => ApiClient().removeToken());

  testWidgets('bản build không có mã Google thì màn đăng nhập và đăng ký không có nút Google', (tester) async {
    await _pump(tester, picker: _FakePicker(configured: false));
    expect(find.text(_button), findsNothing);
    expect(find.text('hoặc'), findsNothing);
    await _tap(tester, 'Tạo tài khoản miễn phí');
    expect(find.text(_button), findsNothing);
  });

  testWidgets('người mới: chọn tài khoản Google, chọn trình độ, không hỏi tên đăng nhập hay mật khẩu', (tester) async {
    final server = _Server((body) => body['trinhDo'] == null ? _needs('signup_required') : _json({'message': 'Máy chủ bận.'}, 500));
    await http.runWithClient(() async {
      final auth = await _pump(tester);
      await _tap(tester, _button);

      expect(find.textContaining('Bạn đang ở đâu'), findsOneWidget);
      expect(find.text('Tài khoản Google: lan@example.com'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);

      // Server hỏng thì ở lại màn này, chọn lại được và bấm tiếp được.
      await _tap(tester, 'Bắt đầu từ N5');
      expect(find.text('Máy chủ bận.'), findsOneWidget);
      expect(auth.pendingGoogleSignup, isNotNull);
      expect(server.bodies, [
        {'idToken': 'google-token'},
        {'idToken': 'google-token', 'trinhDo': 'N5'},
      ]);

      // Lùi về thì nút Google bấm lại được.
      await tester.tap(find.byTooltip('Về bước trước'));
      await tester.pumpAndSettle();
      expect(find.text(_button), findsOneWidget);
    }, () => server.client);
  });

  test('tạo xong hoặc đã từng vào: có phiên, có hồ sơ, không còn tài khoản chờ', () async {
    final server = _Server((body) => body['trinhDo'] == null ? _needs('signup_required') : _signedIn());
    await http.runWithClient(() async {
      final auth = AuthProvider(googlePicker: _FakePicker());
      await auth.signInWithGoogle('t');
      expect(auth.pendingGoogleSignup, (idToken: 't', email: 'lan@example.com'));
      expect(auth.isAuthenticated, isFalse);

      await auth.signInWithGoogle('t', level: 'N4');
      expect(auth.isAuthenticated, isTrue);
      expect(auth.user?.username, 'nguyenlan');
      expect(auth.user?.hasPassword, isFalse);
      expect(auth.pendingGoogleSignup, isNull);
      expect((ApiClient().getToken(), ApiClient().getRefreshToken()), ('access', 'refresh'));
    }, () => server.client);
  });

  testWidgets('vào được thì router rời màn đăng nhập, kể cả đang ở hộp nối tài khoản hay màn chọn trình độ', (tester) async {
    for (final (first, button) in [('link_required', 'Nối và vào học'), ('signup_required', 'Bắt đầu từ N5')]) {
      final server = _Server((body) => body.length == 1 ? _needs(first) : _signedIn());
      await http.runWithClient(() async {
        final auth = AuthProvider(googlePicker: _FakePicker());
        await auth.init();
        final router = GoRouter(
          initialLocation: '/login',
          refreshListenable: auth,
          redirect: (context, state) => AppRouter.resolveRedirect(
            location: state.uri.toString(),
            from: null,
            sessionRestored: true,
            isAuthenticated: auth.isAuthenticated,
            isAdmin: false,
          ),
          routes: [
            GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
            GoRoute(path: '/register/google', builder: (context, state) => const GoogleSignupScreen()),
            GoRoute(path: '/home', builder: (context, state) => const Scaffold(body: Text('trang chủ'))),
          ],
        );
        addTearDown(router.dispose);
        tester.view.physicalSize = const Size(500, 1800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(ChangeNotifierProvider.value(
          key: ValueKey(first),
          value: auth,
          child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        ));
        await tester.pumpAndSettle();
        await _tap(tester, _button);
        if (first == 'link_required') {
          await tester.enterText(
              find.descendant(of: find.byType(GoogleLinkDialog), matching: find.byType(TextFormField)), 'mat-khau');
        }
        await _tap(tester, button);

        expect(find.text('trang chủ'), findsOneWidget, reason: first);
        expect(find.byType(GoogleLinkDialog), findsNothing);
        expect(tester.takeException(), isNull);
        await ApiClient().removeToken();
      }, () => server.client);
    }
  });

  testWidgets('email trùng tài khoản cũ: hỏi mật khẩu, sai thì báo ngay trong hộp và cho nhập lại', (tester) async {
    final server = _Server((body) => body['password'] == null
        ? _needs('link_required')
        : _json({'message': 'Mật khẩu không đúng.', 'code': 'WRONG_PASSWORD'}, 401));
    await http.runWithClient(() async {
      await _pump(tester);
      await _tap(tester, _button);

      expect(find.byType(GoogleLinkDialog), findsOneWidget);
      expect(find.textContaining('lan@example.com'), findsOneWidget);

      await _tap(tester, 'Nối và vào học');
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(server.bodies, hasLength(1));

      await tester.enterText(
          find.descendant(of: find.byType(GoogleLinkDialog), matching: find.byType(TextFormField)), 'doan-bua');
      await _tap(tester, 'Nối và vào học');
      expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
      expect(server.bodies.last, {'idToken': 'google-token', 'password': 'doan-bua'});

      await _tap(tester, 'Huỷ');
      expect(find.byType(GoogleLinkDialog), findsNothing);
      expect(find.text(_button), findsOneWidget);
    }, () => server.client);
  });

  testWidgets('quên mật khẩu cũ thì sang được màn lấy lại mật khẩu', (tester) async {
    final server = _Server((_) => _needs('link_required'));
    await http.runWithClient(() async {
      await _pump(tester);
      await _tap(tester, _button);
      await tester.tap(find.descendant(of: find.byType(GoogleLinkDialog), matching: find.text('Quên mật khẩu?')));
      await tester.pumpAndSettle();
      expect(find.byType(GoogleLinkDialog), findsNothing);
      expect(find.text(_button), findsNothing);
    }, () => server.client);
  });

  testWidgets('đóng bảng chọn tài khoản thì im lặng; lỗi của Google thì báo dưới nút', (tester) async {
    final server = _Server((_) => _signedIn());
    final picker = _FakePicker()..answer = null;
    await http.runWithClient(() async {
      await _pump(tester, picker: picker);
      await _tap(tester, _button);
      expect(server.bodies, isEmpty);
      expect(find.text(_button), findsOneWidget);

      picker.answer = ApiException('Chưa mở được đăng nhập Google.');
      await _tap(tester, _button);
      expect(find.text('Chưa mở được đăng nhập Google.'), findsOneWidget);
    }, () => server.client);
  });

  testWidgets('mở thẳng màn chọn trình độ khi chưa chọn tài khoản Google: về đăng nhập', (tester) async {
    await _pump(tester, location: '/register/google');
    expect(find.text('Vào học'), findsOneWidget);
  });

  testWidgets('tài khoản không có mật khẩu: xoá tài khoản bằng cách chọn lại tài khoản Google', (tester) async {
    final deletes = <Object?>[];
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/users/google')) return _signedIn();
      deletes.add(jsonDecode(request.body));
      return _json({'message': 'Đây không phải tài khoản Google bạn dùng để đăng nhập.'}, 403);
    });
    await http.runWithClient(() async {
      final auth = AuthProvider(googlePicker: _FakePicker());
      await tester.runAsync(() => auth.signInWithGoogle('t'));
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(theme: AppTheme.lightTheme, home: const Scaffold(body: DeleteAccountDialog())),
      ));

      FilledButton confirm() => tester.widget(find.widgetWithText(FilledButton, 'Xoá vĩnh viễn'));
      expect(find.byType(TextFormField), findsNothing);
      expect(confirm().onPressed, isNull, reason: 'chưa xác nhận với Google thì chưa xoá được');

      await _tap(tester, _button);
      expect(deletes, isEmpty, reason: 'chọn tài khoản chưa phải là xoá');
      await _tap(tester, 'Xoá vĩnh viễn');

      expect(deletes, [
        {'idToken': 'google-token'},
      ]);
      expect(find.textContaining('không phải tài khoản Google'), findsOneWidget);
      expect(find.text(_button), findsOneWidget, reason: 'chọn nhầm thì chọn lại được');
    }, () => client);
  });

  test('hồ sơ lưu trên máy giữ cờ chưa có mật khẩu; bản lưu cũ coi là có mật khẩu', () {
    final user = User.fromJson({'_id': 'u', 'password_set': false});
    expect(User.fromJson(user.toJson()).hasPassword, isFalse);
    expect(User.fromJson({'_id': 'u'}).hasPassword, isTrue);
  });

  test('nhận ra trình duyệt nhúng của Zalo, Messenger; không nhận nhầm Chrome và Safari', () {
    const embedded = [
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148 Zalo iOS/600 ZaloTheme/light',
      'Mozilla/5.0 (Linux; Android 14; SM-A546E; wv) AppleWebKit/537.36 Version/4.0 Chrome/130.0 Mobile Safari/537.36',
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148 [FBAN/MessengerForiOS;FBAV/480.0]',
    ];
    const real = [
      '',
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Version/18.0 Mobile/15E148 Safari/604.1',
      'Mozilla/5.0 (Linux; Android 14; SM-A546E) AppleWebKit/537.36 Chrome/130.0 Mobile Safari/537.36',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130.0 Safari/537.36 Edg/130.0',
    ];
    for (final agent in embedded) {
      expect(isInAppUserAgent(agent), isTrue, reason: agent);
    }
    for (final agent in real) {
      expect(isInAppUserAgent(agent), isFalse, reason: agent);
    }
  });
}
