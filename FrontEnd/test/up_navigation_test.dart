import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/router/app_router.dart';
import 'package:apphoctiengnnhat/app/router/parent_route.dart';
import 'package:apphoctiengnnhat/app/shell/app_navigation.dart';
import 'package:apphoctiengnnhat/shared/widgets/app_scaffold.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_controls.dart';
import 'package:apphoctiengnnhat/shared/widgets/line_icon.dart';
import 'package:apphoctiengnnhat/shared/widgets/up_navigation.dart';

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

String? _parentOf(BuildContext context, String location) =>
    parentRouteOf(location, routes: AppRouter.contract, destinations: AppNavigation.destinations(context));

/// App nhỏ: trang [start] mở thẳng (như F5 hay bấm thông báo), không có gì để pop.
GoRouter _router(String start, Widget Function(String path) page) => GoRouter(
      initialLocation: start,
      routes: [
        for (final path in ['/study', '/review', '/kanji', '/kanji/:id', '/kanji/:id/write', '/srs', '/goals', '/progress'])
          GoRoute(path: path, builder: (context, state) => page(path)),
      ],
    );

Widget _app(GoRouter router) => MaterialApp.router(
      localizationsDelegates: _delegates,
      supportedLocales: const [Locale('vi', 'VN')],
      locale: const Locale('vi', 'VN'),
      routerConfig: router,
      builder: (context, child) => UpNavigation(parentOf: _parentOf, child: child!),
    );

void main() {
  group('trang cha', () {
    late List<AppDestination> destinations;

    Future<void> load(WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: _delegates,
        supportedLocales: const [Locale('vi', 'VN')],
        locale: const Locale('vi', 'VN'),
        home: Builder(builder: (ctx) {
          context = ctx;
          return const SizedBox.shrink();
        }),
      ));
      await tester.pump(); // bản dịch nạp bất đồng bộ
      destinations = AppNavigation.destinations(context);
    }

    String? parent(String location) =>
        parentRouteOf(location, routes: AppRouter.contract, destinations: destinations);

    testWidgets('tab là gốc; trang lồng về trang có thật gần nhất; trang cấp một về hub chứa nó', (tester) async {
      await load(tester);

      for (final root in ['/home', '/study', '/review', '/progress', '/account']) {
        expect(parent(root), isNull, reason: root);
      }
      expect(parent('/kanji/123/write'), '/kanji/123');
      expect(parent('/kanji/123'), '/kanji');
      expect(parent('/vocabulary/sets/N5.family.2'), '/vocabulary', reason: '/vocabulary/sets không phải trang');
      expect(parent('/exercise/result/9'), '/exercise');
      expect(parent('/flashcards/1/cards/new'), '/flashcards/1');
      expect(parent('/admin/users'), '/admin');
      expect(parent('/kanji'), '/study');
      expect(parent('/srs'), '/review');
      expect(parent('/goals'), '/progress');
      expect(parent('/settings'), '/account');
      expect(parent('/forgot-password'), '/login');
      expect(parent('/login'), isNull);
      expect(parent('/khong-co-trang-nay'), isNull, reason: 'địa chỉ lạ để trang 404 lo');
    });
  });

  group('AppScaffold mở thẳng bằng link', () {
    testWidgets('không có gì để pop thì có nút quay lên về trang cha', (tester) async {
      final router = _router('/kanji/123', (path) => AppScaffold(title: 'Trang $path', body: Text('ở $path')));
      addTearDown(router.dispose);
      await tester.pumpWidget(_app(router));
      await tester.pumpAndSettle();

      expect(find.text('ở /kanji/:id'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('ở /kanji'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('ở /study'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing, reason: 'tab là gốc, không có nút quay lên');
    });

    testWidgets('mở bằng push thì vẫn là nút Back thường, pop về đúng trang trước', (tester) async {
      final router = _router('/review', (path) => AppScaffold(title: 'Trang $path', body: Text('ở $path')));
      addTearDown(router.dispose);
      await tester.pumpWidget(_app(router));
      await tester.pumpAndSettle();

      router.push('/kanji/123');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('ở /review'), findsOneWidget, reason: 'pop về trang trước, không nhảy sang trang cha');
    });

    testWidgets('thanh đầu trang Cozy (phiên ôn) mở thẳng: nút đóng về trang cha thay vì đứng im', (tester) async {
      final router = _router(
        '/srs',
        (path) => Scaffold(body: Column(children: [const CozyTopBar(title: 'Ôn', leading: CozyIcon.close), Text('ở $path')])),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(_app(router));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(CozyIconButton).first);
      await tester.pumpAndSettle();
      expect(find.text('ở /review'), findsOneWidget);
    });

    testWidgets('từ trang chi tiết trong shell bấm sang tab khác thì không treo', (tester) async {
      Widget page(String path) => AppScaffold(title: 'Trang $path', body: Text('ở $path'));
      final router = GoRouter(
        initialLocation: '/lessons/1',
        routes: [
          ShellRoute(
            builder: (context, state, child) => Scaffold(body: child),
            routes: [
              GoRoute(path: '/home', builder: (_, __) => page('/home')),
              GoRoute(
                path: '/lessons',
                builder: (_, __) => page('/lessons'),
                routes: [GoRoute(path: ':id', builder: (_, __) => page('/lessons/:id'))],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(_app(router));
      await tester.pumpAndSettle();

      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.text('ở /home'), findsOneWidget);
    });
  });
}
