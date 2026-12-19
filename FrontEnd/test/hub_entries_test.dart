import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/router/app_router.dart';
import 'package:apphoctiengnnhat/app/shell/app_navigation.dart';
import 'package:apphoctiengnnhat/app/shell/hub_screen.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/shared/widgets/cozy_marks.dart';
import 'package:apphoctiengnnhat/shared/widgets/hub_tile.dart';

/// Gom route theo đường dẫn đầy đủ, kể cả route con.
Map<String, GoRoute> _routes(List<RouteBase> routes, [String parent = '']) {
  final found = <String, GoRoute>{};
  for (final route in routes) {
    var prefix = parent;
    if (route is GoRoute) {
      final base = parent == '/' ? '' : parent;
      prefix = route.path.startsWith('/') ? route.path : '$base/${route.path}';
      found[prefix] = route;
    }
    found.addAll(_routes(route.routes, prefix));
  }
  return found;
}

void main() {
  testWidgets('mở một mục từ trang hub rồi bấm Back của Android thì về lại hub, không thoát app',
      (tester) async {
    final router = _hubRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_hubApp(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hồ sơ'));
    await tester.pumpAndSettle();
    expect(find.text('Trang hồ sơ'), findsOneWidget);

    // Nút Back hệ thống: hệ điều hành gửi popRoute; còn trang để quay lại thì app xử lý (true).
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue, reason: 'không còn trang nào phía sau: Android đóng luôn app');
    expect(find.text('Trang hồ sơ'), findsNothing);
    expect(find.text('Hồ sơ'), findsOneWidget);
  });

  testWidgets('không ô nào trên trang hub dẫn về một trang hub khác',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN')],
      locale: const Locale('vi', 'VN'),
      home: Builder(builder: (ctx) {
        context = ctx;
        return const SizedBox.shrink();
      }),
    ));
    await tester.pump();

    final router = AppRouter.create(AuthProvider());
    addTearDown(router.dispose);
    final routes = _routes(router.configuration.routes);

    final loops = <String>[];
    for (final destination in AppNavigation.destinations(context)) {
      for (final entry in destination.entries) {
        final route = routes[entry.path];
        expect(route, isNotNull, reason: '${entry.path} chưa có route');
        final state = GoRouterState(
          router.configuration,
          uri: Uri.parse(entry.path),
          matchedLocation: entry.path,
          fullPath: entry.path,
          pathParameters: const {},
          pageKey: ValueKey(entry.path),
        );
        if (route!.builder!(context, state) is HubScreen) {
          loops.add('${entry.label} (${entry.path})');
        }
      }
    }

    expect(loops, isEmpty,
        reason: 'Bấm vào ô mà chỉ thấy lại trang hub: ${loops.join(', ')}');
  });

  testWidgets('mọi màn sau đăng nhập đều tô sáng một mục trên thanh điều hướng',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN')],
      locale: const Locale('vi', 'VN'),
      home: Builder(builder: (ctx) {
        context = ctx;
        return const SizedBox.shrink();
      }),
    ));
    await tester.pump();

    final destinations = AppNavigation.destinations(context);
    const outsideShell = {
      '/splash',
      '/forbidden',
      '/lessons/:id/study',
      '/jlpt/:examId/exam',
      '/flashcards/:deckId/study',
      '/vocabulary/study',
      '/admin/lessons/:id/transcript',
    };
    final unmatched = [
      for (final path in AppRouter.contract)
        // Trang mở cho mọi người (chính sách, giới thiệu) đứng ngoài khung
        // điều hướng như trang đăng nhập, nên không tô sáng mục nào.
        if (!AppRouter.publicPaths.contains(path) &&
            !AppRouter.openPaths.contains(path) &&
            !outsideShell.contains(path) &&
            AppNavigation.indexOfLocation(
                    destinations, path.replaceAll(RegExp(r':\w+'), 'x')) <
                0)
          path,
    ];

    expect(unmatched, isEmpty,
        reason: 'Mở các màn này thì thanh dưới tô sáng nhầm Trang chủ');
  });

  testWidgets('mỗi hub có nhiều nhất một mục đề cử và không nhóm nào quá bốn mục',
      (tester) async {
    final context = await _navContext(tester);

    final tooMany = <String>[];
    final ungrouped = <String>[];
    for (final destination in AppNavigation.destinations(context)) {
      if (!destination.isHub) continue;

      expect(destination.entries.where((e) => e.featured).length,
          lessThanOrEqualTo(1),
          reason: '${destination.label}: mọi thứ nổi bật thì không gì nổi bật');

      for (final group in destination.groups.entries) {
        if (group.key == null) {
          ungrouped.addAll(group.value.map((e) => '${destination.label}/${e.label}'));
        }
        if (group.value.length > 4) {
          tooMany.add('${destination.label} › ${group.key} (${group.value.length} mục)');
        }
      }
    }

    expect(tooMany, isEmpty,
        reason: 'Quá bốn mục một nhóm thì người học phải đọc hết mới tìm ra mục mình cần');
    expect(ungrouped, isEmpty,
        reason: 'Mục không có nhóm rơi vào một lưới không tiêu đề ở đầu trang');
  });

  testWidgets('Gói dịch vụ tạm ẩn: không hub nào dẫn tới trang có giá tiền', (tester) async {
    final context = await _navContext(tester);

    for (final destination in AppNavigation.destinations(context)) {
      expect(destination.entries.map((e) => e.path), isNot(contains('/payment')), reason: destination.label);
    }
  });

  testWidgets('không hub nào có hai nhãn mà nhãn này là phần đầu của nhãn kia',
      (tester) async {
    final context = await _navContext(tester);

    final confusable = <String>[];
    for (final destination in AppNavigation.destinations(context)) {
      final labels = destination.entries.map((e) => e.label.toLowerCase()).toList();
      for (final label in labels) {
        for (final other in labels) {
          if (label != other && other.startsWith(label)) {
            confusable.add('${destination.label}: "$label" vs "$other"');
          }
        }
      }
    }

    // "Thông báo" và "Cài đặt thông báo" từng đứng cạnh nhau ở hub Tài khoản.
    expect(confusable, isEmpty,
        reason: 'Hai nhãn lệch nhau vài chữ ở cùng một cấp thì người học bấm sai');
  });

  testWidgets('trang hub dựng thẻ đề cử trước, rồi từng nhóm có tiêu đề', (tester) async {
    // Bề rộng đủ cho lưới nhiều cột, để so được thẻ đề cử với một ô thường.
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(initialLocation: '/study', routes: [
      GoRoute(path: '/study', builder: (context, state) => const HubScreen(destinationPath: '/study')),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(_hubApp(router));
    await tester.pumpAndSettle();

    // Tiêu đề nhóm viết hoa khi vẽ nên tìm theo widget, không theo chữ hiển thị.
    Finder group(String title) => find.byWidgetPredicate((w) => w is SectionLabel && w.text == title);
    expect(group('Kho nội dung'), findsOneWidget);
    expect(group('Luyện tập'), findsOneWidget);
    expect(group('Nghe, đọc và tra'), findsOneWidget);

    // Lối đi chính nằm trên mọi tiêu đề nhóm.
    expect(
      tester.getRect(find.text('Lộ trình')).top,
      lessThan(tester.getRect(group('Kho nội dung')).top),
    );
    // ...và là thẻ rộng cả hàng, không phải một ô cùng cỡ với các ô khác.
    expect(
      tester.getSize(find.byType(HubFeatureTile)).width,
      greaterThan(tester.getSize(find.byType(HubTile).first).width),
    );

    expect(tester.takeException(), isNull);
  });
}

/// Một `BuildContext` có localization, đủ để đọc `AppNavigation.destinations`.
Future<BuildContext> _navContext(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('vi', 'VN')],
    locale: const Locale('vi', 'VN'),
    home: Builder(builder: (ctx) {
      context = ctx;
      return const SizedBox.shrink();
    }),
  ));
  await tester.pump();
  return context;
}

/// Router tối thiểu: trang hub Tài khoản và một trang con.
GoRouter _hubRouter() => GoRouter(initialLocation: '/account', routes: [
      GoRoute(path: '/account', builder: (context, state) => const HubScreen(destinationPath: '/account')),
      GoRoute(path: '/profile', builder: (context, state) => const Scaffold(body: Text('Trang hồ sơ'))),
    ]);

Widget _hubApp(GoRouter router) => MaterialApp.router(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN')],
      locale: const Locale('vi', 'VN'),
      routerConfig: router,
    );
