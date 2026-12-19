import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/home/models/next_lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/models/course_path.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/providers/course_path_provider.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/course_path_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/services/course_path_service.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/course_level_tabs.dart';

Lesson _lesson(String id, int order, String title) => Lesson.fromJson({
      '_id': id,
      'title': 'Tình huống: $title',
      'level': 'N5',
      'order': order,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    });

/// Trả lộ trình dựng sẵn; ghi lại trình độ đã được hỏi.
class _FakeCoursePathService extends CoursePathService {
  final levels = <String>[];
  bool offline = false;

  @override
  Future<CoursePath> load({required String level}) async {
    levels.add(level);
    if (offline) throw NetworkException('mất mạng');
    return buildCoursePath(
      level: level,
      lessons: [
        _lesson('a', 1, 'Chào hỏi'),
        _lesson('b', 2, 'Hỏi đường'),
        _lesson('c', 3, 'Đi chợ'),
      ],
      progress: [
        LessonProgressSummary(
            lessonId: 'a',
            isCompleted: true,
            lastStudiedAt: DateTime.utc(2026, 1, 1)),
      ],
    );
  }
}

Future<_FakeCoursePathService> _pump(WidgetTester tester, Size size, {String location = '/roadmap'}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final service = _FakeCoursePathService();
  final router = GoRouter(initialLocation: location, routes: [
    GoRoute(
        path: '/roadmap',
        builder: (context, state) => CoursePathScreen(initialLevel: state.uri.queryParameters['level'])),
    GoRoute(
        path: '/lessons',
        builder: (context, state) => const Scaffold(body: Text('Danh sách bài học'))),
    GoRoute(path: '/kana', builder: (context, state) => const Scaffold(body: Text('Màn bảng chữ cái'))),
    GoRoute(
        path: '/lessons/:id',
        builder: (context, state) => Scaffold(
            appBar: AppBar(leading: const BackButton()), body: Text('Bài ${state.pathParameters['id']}'))),
  ]);
  addTearDown(router.dispose);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => CoursePathProvider(service: service)),
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return service;
}

void main() {
  // Chặng ôn đã qua đọc từ bộ nhớ máy.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('lộ trình cho biết trình độ, số bài đã xong và bài nào học tiếp',
      (tester) async {
    final service = await _pump(tester, const Size(500, 1000));

    expect(service.levels, ['N5'], reason: 'hồ sơ chưa có trình độ thì mở N5');
    expect(find.text('Còn 2 bài và 1 chặng ôn\nlà xong N5'), findsOneWidget);
    expect(find.descendant(of: find.byType(CourseLevelTabs), matching: find.text('1/3 bài')), findsOneWidget,
        reason: 'ô trình độ đang chọn ghi số bài đã xong');
    expect(find.text('Bạn đang ở Bài 2'), findsOneWidget);

    expect(find.text('Chào hỏi'), findsOneWidget);
    expect(find.text('Hỏi đường'), findsOneWidget);
    expect(find.text('Đi chợ'), findsOneWidget);

    // Chỉ bài đang học có nút "Học tiếp"; bài khác ghi đã xong hay nên học sau bài nào.
    expect(find.text('Học tiếp'), findsOneWidget);
    expect(find.text('ĐANG HỌC · BÀI 2'), findsOneWidget);
    expect(find.text('Xong'), findsNWidgets(1));
    expect(find.text('Sau Bài 2'), findsOneWidget);
  });

  testWidgets('chạm một chặng thì mở đúng bài đó', (tester) async {
    await _pump(tester, const Size(500, 1000));

    await tester.tap(find.text('Hỏi đường'));
    await tester.pumpAndSettle();

    expect(find.text('Bài b'), findsOneWidget);
  });

  testWidgets('lối vào chỉ định cấp nào thì mở đúng cấp đó', (tester) async {
    final service = await _pump(tester, const Size(500, 1000), location: '/roadmap?level=N4');

    expect(service.levels, ['N4'], reason: 'thẻ "Lộ trình N4" không được mở ra N5');
    expect(find.text('Còn 2 bài và 1 chặng ôn\nlà xong N4'), findsOneWidget);
  });

  testWidgets('học một bài rồi quay về thì tải lại; mất mạng lúc đó vẫn giữ lộ trình đang xem', (tester) async {
    final service = await _pump(tester, const Size(500, 1000));

    await tester.tap(find.text('Hỏi đường'));
    await tester.pumpAndSettle();
    service.offline = true;
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(service.levels, ['N5', 'N5']);
    expect(find.text('Còn 2 bài và 1 chặng ôn\nlà xong N5'), findsOneWidget);
  });

  testWidgets('đổi trình độ thì tải lại lộ trình của cấp đó', (tester) async {
    final service = await _pump(tester, const Size(500, 1000));

    await tester.tap(find.text('N4'));
    await tester.pumpAndSettle();

    expect(service.levels, ['N5', 'N4']);
    expect(find.text('Còn 2 bài và 1 chặng ôn\nlà xong N4'), findsOneWidget);
    // Lộ trình luôn thuộc về một trình độ.
    expect(find.text('Mọi trình độ'), findsNothing);
  });

  testWidgets('có đường sang danh sách bài để tìm theo chủ đề', (tester) async {
    await _pump(tester, const Size(500, 1000));

    await tester.tap(find.text('Tìm bài theo chủ đề'));
    await tester.pumpAndSettle();

    expect(find.text('Danh sách bài học'), findsOneWidget);
  });

  testWidgets('N5 có bước bảng chữ cái trước Bài 1; trình độ khác thì không', (tester) async {
    await _pump(tester, const Size(500, 1000));

    expect(find.text('Bảng chữ cái'), findsOneWidget);
    await tester.tap(find.text('Bảng chữ cái'));
    await tester.pumpAndSettle();
    expect(find.text('Màn bảng chữ cái'), findsOneWidget);

    final router = GoRouter.of(tester.element(find.text('Màn bảng chữ cái')));
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('N4'));
    await tester.pumpAndSettle();
    expect(find.text('Bảng chữ cái'), findsNothing);
  });

  testWidgets('lộ trình không tràn ở bề rộng 320 khi phóng cỡ chữ gấp đôi',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(initialLocation: '/roadmap', routes: [
      GoRoute(path: '/roadmap', builder: (context, state) => const CoursePathScreen()),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(
            create: (_) => CoursePathProvider(service: _FakeCoursePathService())),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
