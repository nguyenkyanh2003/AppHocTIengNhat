import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/auth/services/auth_service.dart';
import 'package:apphoctiengnnhat/features/news/providers/news_provider.dart';
import 'package:apphoctiengnnhat/features/news/screens/news_list_screen.dart';
import 'package:apphoctiengnnhat/features/news/widgets/ai_written_tag.dart';
import 'package:apphoctiengnnhat/shared/models/user.dart';

/// Người học N5; đăng nhập không chạm mạng.
class _LearnerAuth extends AuthService {
  @override
  Future<User> login(String username, String password) async => User(
        id: 'u-1',
        username: username,
        email: 'hoc@example.com',
        role: 'user',
        currentLevel: 'N5',
        createdAt: DateTime(2026),
      );

  @override
  Future<void> saveUserToLocal(User user) async {}

  @override
  Future<User?> getUserFromLocal() async => null;
}

/// Kho bài như dữ liệu thật: chưa có bài N5, có bài N4.
final _requests = <String?>[];
final _client = MockClient((request) async {
  final level = request.url.queryParameters['level'];
  _requests.add(level);
  final items = level == 'N4'
      ? [
          {'_id': 'n1', 'title': '日本料理', 'description': 'Món Nhật', 'content_html': '<p>本文</p>', 'level': 'N4', 'createdAt': '2026-09-08T00:00:00Z'},
        ]
      : <Map<String, Object?>>[];
  return http.Response(
    jsonEncode({'data': items, 'page': 1, 'limit': 20, 'total': items.length, 'totalPages': 1}),
    200,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
});

void main() {
  setUp(() {
    _requests.clear();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('người học N5 mở Tin tức: kho chưa có bài N5 thì hiện bài N4 và nói rõ vì sao', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = AuthProvider(authService: _LearnerAuth());
    await auth.login('hoc-vien', 'mat-khau');

    await http.runWithClient(() async {
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => NewsProvider()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: GoRouter(routes: [GoRoute(path: '/', builder: (_, __) => const NewsListScreen())]),
        ),
      ));
      await tester.pumpAndSettle();
    }, () => _client);

    expect(_requests, ['N5', 'N4'], reason: 'mở đúng cấp hồ sơ trước, không mở "Tất cả"');
    expect(find.text('日本料理'), findsOneWidget);
    expect(find.text('Chưa có bài N5 nên đang hiện bài N4, cấp gần trình độ của bạn nhất.'), findsOneWidget);
    expect(find.byType(AiWrittenTag), findsOneWidget, reason: 'thẻ bài ghi rõ do AI soạn');
    expect(find.textContaining('lượt xem'), findsNothing);
  });
}
