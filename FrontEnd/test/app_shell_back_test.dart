import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/app.dart';
import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/shell/app_shell.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/srs/providers/srs_provider.dart';

void main() {
  testWidgets('Back ở gốc một tab về Trang chủ, ở Trang chủ mới thoát app', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    GoRoute page(String path) => GoRoute(path: path, builder: (context, state) => Text('trang $path'));
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShell(child: child),
          routes: [page('/home'), page('/study'), page('/kanji')],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SrsProvider()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        supportedLocales: const [Locale('vi', 'VN')],
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    router.push('/kanji');
    await tester.pumpAndSettle();
    expect(find.text('trang /kanji'), findsOneWidget);

    await back();
    expect(find.text('trang /study'), findsOneWidget, reason: 'trang mở chồng tự lùi trước');
    await back();
    expect(find.text('trang /home'), findsOneWidget);
    expect(exits, 0);
    await back();
    expect(exits, 1);
  });

  test('giờ và pin của máy có chữ tương phản với nền app ở cả hai giao diện', () {
    expect(systemBarsFor(Brightness.light).statusBarIconBrightness, Brightness.dark);
    expect(systemBarsFor(Brightness.dark).statusBarIconBrightness, Brightness.light);
    expect(systemBarsFor(Brightness.light).statusBarBrightness, Brightness.light);
  });
}
