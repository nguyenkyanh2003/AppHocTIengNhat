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

import 'package:apphoctiengnnhat/app/app_version.dart';
import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/app/theme/theme_provider.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/utils/vnd.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/auth/services/auth_service.dart';
import 'package:apphoctiengnnhat/features/auth/widgets/register_level_footer.dart';
import 'package:apphoctiengnnhat/features/billing/models/payment_plan.dart';
import 'package:apphoctiengnnhat/features/billing/screens/payment_screen.dart';
import 'package:apphoctiengnnhat/features/settings/models/privacy_policy.dart';
import 'package:apphoctiengnnhat/features/settings/providers/settings_provider.dart';
import 'package:apphoctiengnnhat/features/settings/screens/about_screen.dart';
import 'package:apphoctiengnnhat/features/settings/screens/privacy_policy_screen.dart';
import 'package:apphoctiengnnhat/features/settings/screens/settings_screen.dart';
import 'package:apphoctiengnnhat/shared/models/user.dart';

/// Tài khoản giả: đăng nhập luôn được, xoá tài khoản chỉ nhận đúng mật khẩu.
class _FakeAuth extends AuthService {
  _FakeAuth({this.role = 'user'});

  final String role;
  final deleted = <String>[];

  @override
  Future<User> login(String username, String password) async =>
      User(id: 'u-1', username: username, email: 'hoc@example.com', role: role, createdAt: DateTime(2026));

  @override
  Future<void> saveUserToLocal(User user) async {}

  @override
  Future<User?> getUserFromLocal() async => null;

  @override
  Future<void> deleteAccount({String? password, String? googleToken}) async {
    if (password != 'dung-mat-khau') throw ApiException('Mật khẩu không đúng.', statusCode: 403);
    deleted.add(password!);
  }

  @override
  Future<void> forgetDeviceData(String userId) async {}
}

Widget _app(GoRouter router, {AuthProvider? auth}) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: auth ?? AuthProvider(authService: _FakeAuth())),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        locale: const Locale('vi', 'VN'),
        supportedLocales: const [Locale('vi', 'VN')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    );

GoRouter _router(Widget home) => GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => home),
      GoRoute(path: '/login', builder: (_, __) => const Scaffold(body: Text('Trang đăng nhập'))),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyPolicyScreen()),
      GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
    ]);

Future<AuthProvider> _signedIn({String role = 'user'}) async {
  final auth = AuthProvider(authService: _FakeAuth(role: role));
  await auth.login('hoc-vien', 'mat-khau');
  return auth;
}

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('tiền VND', () {
    test('viết theo kiểu Việt: chấm ngăn nghìn, ₫ đứng sau, không ngắt dòng giữa số và ₫', () {
      expect(formatVnd(0), '0 ₫');
      expect(formatVnd(79000), '79.000 ₫');
      expect(formatVnd(790000), '790.000 ₫');
      expect(formatVnd(1234567), '1.234.567 ₫');
      expect(formatVnd(-5000), '-5.000 ₫');
    });
  });

  group('gói dịch vụ', () {
    PaymentPlan plan(String id) => paymentPlans.firstWhere((plan) => plan.id == id);

    test('giá gói năm đúng như lời hứa trên thẻ: bằng 10 tháng', () {
      expect(plan('premium').amount, plan('pro').amount * 10);
      expect(plan('premium').features, contains('Trả một lần cho 12 tháng, bằng giá 10 tháng'));
      expect(plan('pro').price, '79.000 ₫/tháng');
      expect(plan('premium').price, '790.000 ₫/năm');
      expect(plan('basic').price, 'Miễn phí');
    });

    test('mã gói giữ nguyên để khớp yêu cầu cũ trên server', () {
      expect(paymentPlans.map((plan) => plan.id), ['basic', 'pro', 'premium']);
    });

    test('không hứa điều app không có: mọi tính năng đều mở cho gói miễn phí', () {
      final promises = paymentPlans.expand((plan) => plan.features).join('\n').toLowerCase();
      for (final claim in ['quảng cáo', 'không giới hạn', 'ưu tiên', '24/7', 'nâng cao', 'giảm giá', 'export']) {
        expect(promises, isNot(contains(claim)), reason: '"$claim" là tính năng app không có');
      }
    });

    testWidgets('trang gói nói rõ chưa có cổng thanh toán; Huỷ ở hộp xác nhận thì không gửi gì', (tester) async {
      _tallScreen(tester);
      final posted = <String>[];
      final client = MockClient((request) async {
        posted.add(request.url.path);
        return http.Response(jsonEncode({'data': {}}), 200, headers: const {'content-type': 'application/json'});
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(_app(_router(const PaymentScreen())));
        await tester.pumpAndSettle();

        expect(find.textContaining('Mọi tài khoản đều dùng được toàn bộ tính năng'), findsOneWidget);
        expect(find.text('Chưa có cổng thanh toán'), findsOneWidget);
        expect(find.text('Bạn đang dùng Gói cơ bản'), findsOneWidget);

        await tester.tap(find.text('Gói năm'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gửi yêu cầu Gói năm'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Gói năm · 790.000 ₫/năm'), findsOneWidget);
        await tester.tap(find.text('Huỷ'));
        await tester.pumpAndSettle();
      }, () => client);

      expect(posted, isEmpty);
    });
  });

  group('xoá tài khoản', () {
    testWidgets('người học thấy nút Xoá tài khoản; không còn chỗ chọn ngôn ngữ', (tester) async {
      _tallScreen(tester);
      await tester.pumpWidget(_app(_router(const SettingsScreen()), auth: await _signedIn()));
      await tester.pumpAndSettle();

      expect(find.text('Xoá tài khoản'), findsOneWidget);
      expect(find.text('English'), findsNothing);
      expect(find.text('日本語'), findsNothing);
      expect(find.byWidgetPredicate((widget) => widget is DropdownButton<String>), findsNothing);
    });

    testWidgets('quản trị viên không thấy nút xoá, vì server luôn từ chối', (tester) async {
      _tallScreen(tester);
      await tester.pumpWidget(_app(_router(const SettingsScreen()), auth: await _signedIn(role: 'admin')));
      await tester.pumpAndSettle();

      expect(find.text('Xoá tài khoản'), findsNothing);
    });

    testWidgets('sai mật khẩu thì báo ngay trong hộp thoại; đúng thì về trang đăng nhập', (tester) async {
      _tallScreen(tester);
      final auth = await _signedIn();
      await tester.pumpWidget(_app(_router(const SettingsScreen()), auth: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xoá tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Xoá tài khoản?'), findsOneWidget);

      await tester.tap(find.text('Xoá vĩnh viễn'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget, reason: 'không gửi khi chưa nhập mật khẩu');

      await tester.enterText(find.byType(TextFormField), 'doan-bua');
      await tester.tap(find.text('Xoá vĩnh viễn'));
      await tester.pumpAndSettle();
      expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
      expect(find.text('Xoá tài khoản?'), findsOneWidget, reason: 'hộp thoại còn mở để gõ lại');
      expect(auth.user, isNotNull);

      await tester.enterText(find.byType(TextFormField), 'dung-mat-khau');
      await tester.tap(find.text('Xoá vĩnh viễn'));
      await tester.pumpAndSettle();

      expect(auth.user, isNull);
      expect(find.text('Trang đăng nhập'), findsOneWidget);
      expect(find.text('Đã xoá tài khoản và toàn bộ dữ liệu học.'), findsOneWidget);
    });
  });

  group('chính sách riêng tư và giới thiệu', () {
    testWidgets('trang chính sách có ngày cập nhật và đủ các mục', (tester) async {
      _tallScreen(tester);
      await tester.pumpWidget(_app(_router(const PrivacyPolicyScreen())));
      await tester.pumpAndSettle();

      expect(find.textContaining(PrivacyPolicy.updated), findsOneWidget);
      for (final section in PrivacyPolicy.sections) {
        await tester.scrollUntilVisible(find.text(section.title), 200);
        expect(find.text(section.title), findsOneWidget);
      }
    });

    testWidgets('trang giới thiệu lấy phiên bản từ bản build và dẫn sang chính sách', (tester) async {
      _tallScreen(tester);
      await tester.pumpWidget(_app(_router(const AboutScreen())));
      await tester.pumpAndSettle();

      expect(find.text('Phiên bản $appVersionLabel'), findsOneWidget);
      expect(find.text('NGUỒN NỘI DUNG'), findsOneWidget);

      await tester.tap(find.text('Chính sách riêng tư'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
    });

    testWidgets('trang đăng ký dẫn tới chính sách trước khi tạo tài khoản', (tester) async {
      await tester.pumpWidget(_app(_router(const Scaffold(body: Center(child: RegisterPrivacyNote())))));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chính sách riêng tư'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
    });
  });
}
