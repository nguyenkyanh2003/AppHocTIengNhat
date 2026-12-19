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
import 'package:apphoctiengnnhat/app/theme/app_tokens.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';
import 'package:apphoctiengnnhat/features/home/models/next_lesson.dart';
import 'package:apphoctiengnnhat/features/home/providers/home_provider.dart';
import 'package:apphoctiengnnhat/features/home/screens/home_screen.dart';
import 'package:apphoctiengnnhat/features/home/services/home_service.dart';
import 'package:apphoctiengnnhat/features/home/widgets/home_header.dart';
import 'package:apphoctiengnnhat/features/home/widgets/home_layout.dart';
import 'package:apphoctiengnnhat/features/home/widgets/home_stat_tiles.dart';
import 'package:apphoctiengnnhat/features/home/widgets/tonight_plan_card.dart';
import 'package:apphoctiengnnhat/features/home/widgets/word_of_day_card.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';
import 'package:apphoctiengnnhat/features/news/providers/news_provider.dart';
import 'package:apphoctiengnnhat/features/notifications/providers/notification_provider.dart';
import 'package:apphoctiengnnhat/features/notifications/services/notification_service.dart';
import 'package:apphoctiengnnhat/features/quests/providers/quest_provider.dart';
import 'package:apphoctiengnnhat/features/srs/providers/srs_provider.dart';
import 'package:apphoctiengnnhat/features/srs/services/srs_service.dart';
import 'package:apphoctiengnnhat/features/streaks/providers/streak_provider.dart';
import 'package:apphoctiengnnhat/features/vocabulary/models/vocabulary.dart';
import 'package:apphoctiengnnhat/shared/widgets/content_pane.dart';

/// Backend rỗng: màn chủ phải dựng được cả khi chưa có streak, tiến độ, từ vựng
/// lẫn tin tức.
MockClient _backend() => MockClient((request) async => http.Response(
      jsonEncode({'data': [], 'total': 0}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ));

/// Dữ liệu Trang chủ giả, không gọi mạng.
class _FakeHomeService extends HomeService {
  _FakeHomeService({this.next, this.word});

  NextLesson? next;
  final Vocabulary? word;
  bool offline = false;

  @override
  Future<HomeToday> loadToday({
    required String fallbackLevel,
    required String wordLevel,
    required DateTime today,
  }) async {
    if (offline) throw Exception('Mất kết nối');
    return (nextLesson: next, wordOfDay: word);
  }
}

/// Số thông báo chưa đọc giả cho chuông Trang chủ.
class _FakeNotificationService extends NotificationService {
  _FakeNotificationService(this.unread);

  final int unread;

  @override
  Future<int> unreadCount() async => unread;
}

/// Số thẻ đến hạn giả cho lời nhắc ôn tập.
class _FakeSrsService extends SrsService {
  _FakeSrsService(this.due);

  final int due;

  @override
  Future<int> fetchDueCount({String? itemType}) async => due;
}

Lesson _lesson({String id = 'l3', int order = 3, String title = 'Tình huống: Chọn cửa hàng phù hợp'}) =>
    Lesson.fromJson({
      '_id': id,
      'title': title,
      'level': 'N4',
      'order': order,
      'vocabularies': ['a', 'b', 'c'],
      'createdAt': '2026-09-01T00:00:00Z',
      'updatedAt': '2026-09-01T00:00:00Z',
    });

Vocabulary _word() => Vocabulary.fromJson({
      '_id': 'v1',
      'word': '猫',
      'hiragana': 'ねこ',
      'meaning': 'con mèo',
      'level': 'N5',
      'examples': [
        {'sentence': '猫が好きです。', 'meaning': 'Tôi thích mèo.'},
      ],
    });

Widget _app({required ThemeData theme, HomeService? service, int unread = 0, SrsService? srs}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/lessons/:id', builder: (context, state) => Text('bài ${state.pathParameters['id']}')),
      GoRoute(path: '/roadmap', builder: (context, state) => const Text('màn lộ trình')),
      GoRoute(path: '/srs', builder: (context, state) => const Text('màn ôn tập')),
      GoRoute(path: '/kana', builder: (context, state) => const Text('màn bảng chữ')),
      GoRoute(path: '/kanji', builder: (context, state) => const Text('màn kanji')),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => StreakProvider()),
      ChangeNotifierProvider(create: (_) => NewsProvider()),
      ChangeNotifierProvider(create: (_) => HomeProvider(service: service)),
      ChangeNotifierProvider(create: (_) => NotificationProvider(service: _FakeNotificationService(unread))),
      ChangeNotifierProvider(create: (_) => SrsProvider(service: srs)),
      ChangeNotifierProvider(create: (_) => QuestProvider()),
    ],
    child: MaterialApp.router(
      theme: theme,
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
  );
}

/// Dựng màn ở một bề rộng cửa sổ và trả lỗi bố cục đầu tiên gặp phải (tràn
/// khung là lỗi, không phải cảnh báo).
Future<Object?> _pumpAt(WidgetTester tester, Size size, ThemeData theme,
    {HomeService? service, int unread = 0, SrsService? srs}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_app(theme: theme, service: service, unread: unread, srs: srs));
  for (var frame = 0; frame < 8; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    final error = tester.takeException();
    if (error != null) return error;
  }
  return null;
}

/// Trang chủ có dữ liệu thật đầy đủ (bài học tiếp theo, từ của ngày) — nạp
/// thẳng vào provider vì `HomeScreen` chỉ nạp khi đã đăng nhập.
Future<Object?> _pumpWithData(WidgetTester tester, Size size, ThemeData theme,
    {int unread = 0, int due = 0}) async {
  final service = _FakeHomeService(
    next: pickNextLesson(level: 'N4', lessons: [for (var i = 1; i <= 19; i++) _lesson(id: 'l$i', order: i)], progress: [
      LessonProgressSummary(lessonId: 'l3', isCompleted: false, lastStudiedAt: DateTime(2026, 9, 27)),
    ]),
    word: _word(),
  );
  final error = await _pumpAt(tester, size, theme, service: service, unread: unread, srs: _FakeSrsService(due));
  if (error != null) return error;
  final context = tester.element(find.byType(HomeScreen));
  await Future.wait([
    context.read<HomeProvider>().load(userLevel: 'N4'),
    context.read<NotificationProvider>().refreshUnreadCount(),
    context.read<SrsProvider>().loadDueCount(),
  ]);
  for (var frame = 0; frame < 4; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    final error = tester.takeException();
    if (error != null) return error;
  }
  return null;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('học xong cập nhật bài kế tiếp, đổi tài khoản không giữ bài cũ khi mất mạng', () async {
    final lessons = [_lesson(), _lesson(id: 'l4', order: 4)];
    final service = _FakeHomeService(
      next: pickNextLesson(level: 'N4', lessons: lessons, progress: []),
      word: _word(),
    );
    final home = HomeProvider(service: service);
    addTearDown(home.dispose);
    await home.load(userLevel: 'N4', userKey: 'u1');
    expect(home.nextLesson.valueOrNull?.lesson?.order, 3);
    service.next = pickNextLesson(level: 'N4', lessons: lessons, progress: [
      LessonProgressSummary(lessonId: 'l3', isCompleted: true, lastStudiedAt: DateTime(2026, 12, 13)),
    ]);
    await home.refreshAfterStudy();
    expect(home.nextLesson.valueOrNull?.lesson?.order, 4);
    expect(home.nextLesson.valueOrNull?.completedInLevel, 1);
    service.offline = true;
    await home.refreshAfterStudy();
    expect(home.nextLesson.valueOrNull?.lesson?.order, 4);
    await home.load(userLevel: 'N5', userKey: 'u2');
    expect(home.nextLesson.errorOrNull, isNotNull);
    expect(home.wordOfDay.valueOrNull, isNull);
  });

  testWidgets('màn rộng đặt tiến độ cạnh bài học và căn giữa cả hai cột', (tester) async {
    await http.runWithClient(() async {
      const windowWidth = 1920.0;
      final error = await _pumpAt(tester, const Size(windowWidth, 1400), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');

      final pane = tester.getRect(find.descendant(of: find.byType(ContentPane), matching: find.byType(Column)).first);
      expect(pane.width, HomeLayout.wideWidth);
      final plan = tester.getRect(find.byType(TonightPlanCard));
      final stats = tester.getRect(find.byType(HomeStatTiles));
      expect(stats.left, greaterThan(plan.right));
      expect(stats.top, plan.top);
      expect((pane.left - (windowWidth - pane.right)).abs(), lessThan(1), reason: 'cột nội dung lệch sang một bên');
    }, _backend);
  });

  testWidgets('màn hẹp tách tên dài khỏi chuông và chuỗi ngày', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Padding(
        padding: const EdgeInsets.all(20),
        child: HomeHeader(
          name: 'Nguyễn Thị Minh Anh', now: DateTime(2026, 12, 13, 20), level: 'N5',
          streakDays: 0, unreadNotifications: 1,
        ),
      )),
    ));
    final name = tester.getRect(find.text('Chào Minh Anh!'));
    expect(name.top, greaterThan(tester.getBottomLeft(find.text('0 ngày')).dy));
    expect(name.width, 320);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quay về từ lối tắt Bảng chữ cũng đọc lại tiến độ', (tester) async {
    var refreshed = 0;
    final router = GoRouter(initialLocation: '/home', routes: [
      GoRoute(path: '/home', builder: (_, state) => Scaffold(
        body: HomeShortcuts(onKanaClosed: () => refreshed++),
      )),
      GoRoute(path: '/kana', builder: (_, state) => const Scaffold(body: Text('Kana'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router));
    await tester.tap(find.text('Bảng chữ'));
    await tester.pumpAndSettle();
    expect(find.text('Kana'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });

  testWidgets('bốn lối tắt dưới thẻ việc tối nay, cùng một hàng', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpAt(tester, const Size(390, 1600), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');

      final labels = ['Từ vựng', 'Kanji', 'Bảng chữ', 'Đọc báo'];
      Finder inShortcuts(String label) =>
          find.descendant(of: find.byType(HomeShortcuts), matching: find.text(label));
      final tops = [for (final label in labels) tester.getTopLeft(inShortcuts(label)).dy];
      for (final top in tops) {
        expect(top, tops.first, reason: 'bốn lối tắt cùng một hàng');
      }
      await tester.tap(inShortcuts('Kanji'));
      await tester.pumpAndSettle();
      expect(find.text('màn kanji'), findsOneWidget);
    }, _backend);
  });

  test('tên gọi trên màn hẹp: hai chữ cuối, bỏ danh xưng viết thường', () {
    expect(shortName('Nguyễn Kỳ Anh'), 'Kỳ Anh');
    expect(shortName('Học viên Demo'), 'Demo');
    expect(shortName('Kỳ Anh'), 'Kỳ Anh');
    expect(shortName('nguyễn kỳ anh'), 'kỳ anh');
    expect(shortName('demo_hocvien'), 'demo_hocvien');
  });

  testWidgets('ô lộ trình mở màn lộ trình', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpWithData(tester, const Size(390, 1600), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Lộ trình N4')));
      await tester.pumpAndSettle();
      expect(find.text('màn lộ trình'), findsOneWidget);
    }, _backend);
  });

  testWidgets('học xong cả trình độ thì nút chính mở lộ trình', (tester) async {
    await http.runWithClient(() async {
      final service = _FakeHomeService(
        next: pickNextLesson(
          level: 'N5',
          lessons: [_lesson(id: 'l1', order: 1), _lesson(id: 'l2', order: 2)],
          progress: [
            LessonProgressSummary(lessonId: 'l1', isCompleted: true, lastStudiedAt: DateTime(2026, 9, 26)),
            LessonProgressSummary(lessonId: 'l2', isCompleted: true, lastStudiedAt: DateTime(2026, 9, 27)),
          ],
        ),
      );
      final error = await _pumpAt(tester, const Size(390, 1600), AppTheme.lightTheme, service: service);
      expect(error, isNull, reason: '$error');
      await tester.element(find.byType(HomeScreen)).read<HomeProvider>().load(userLevel: 'N5');
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.text('Mở lộ trình'));
      await tester.pumpAndSettle();
      expect(find.text('màn lộ trình'), findsOneWidget);
    }, _backend);
  });

  testWidgets('không còn nút làm mới; thay bằng kéo xuống để làm mới', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpAt(tester, const Size(390, 1200), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');
      expect(find.byTooltip('Làm mới'), findsNothing);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.byType(AppBar), findsNothing, reason: 'đầu trang liền nền giấy, không có thanh Material');
    }, _backend);
  });

  testWidgets('chưa có dữ liệu thật: không hiện số giả, mục từ mới ẩn', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpAt(tester, const Size(390, 1400), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');
      expect(find.byType(TonightPlanCard), findsOneWidget);
      expect(find.textContaining(RegExp(r'Bài \d')), findsNothing);
      expect(find.byType(WordOfDayCard), findsNothing);
      expect(find.text('Từ mới hôm nay'), findsNothing);
    }, _backend);
  });

  testWidgets('có dữ liệu: bài học tiếp theo, tiến độ trình độ, từ của ngày kèm câu ví dụ', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpWithData(tester, const Size(390, 1800), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');

      expect(find.text('Bài 3 · Chọn cửa hàng phù hợp'), findsOneWidget, reason: 'bỏ tiền tố "Tình huống:"');
      expect(find.bySemanticsLabel('Lộ trình N4: 0 trên 19 bài, mở lộ trình'), findsOneWidget);
      expect(find.text('Học tiếp Bài 3'), findsOneWidget);

      expect(find.byType(WordOfDayCard), findsOneWidget);
      expect(find.text('ねこ'), findsOneWidget);
      expect(find.text('猫が好きです。'), findsOneWidget);

      await tester.tap(find.text('Học tiếp Bài 3'));
      await tester.pumpAndSettle();
      expect(find.text('bài l3'), findsOneWidget, reason: 'mở đúng bài đang học dở');
    }, _backend);
  });

  testWidgets('có thẻ đến hạn: ôn trước, học sau — nút chính vào phiên ôn', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpWithData(tester, const Size(390, 1800), AppTheme.lightTheme, due: 18);
      expect(error, isNull, reason: '$error');

      expect(find.text('Ôn 18 thẻ đến hạn'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Ôn 18 thẻ đến hạn')).dy,
          lessThan(tester.getTopLeft(find.text('Bài 3 · Chọn cửa hàng phù hợp')).dy),
          reason: 'thẻ đến hạn là việc không chờ được, phải đứng trước bài mới');
      expect(find.text('Bỏ qua ôn, vào thẳng Bài 3'), findsOneWidget);

      await tester.tap(find.text('Bắt đầu ôn 18 thẻ'));
      await tester.pumpAndSettle();
      expect(find.text('màn ôn tập'), findsOneWidget);
    }, _backend);
  });

  testWidgets('không có thẻ đến hạn thì không có bước ôn', (tester) async {
    await http.runWithClient(() async {
      final error = await _pumpWithData(tester, const Size(390, 1800), AppTheme.lightTheme);
      expect(error, isNull, reason: '$error');
      expect(find.textContaining('thẻ đến hạn'), findsNothing);
      expect(find.textContaining('Bỏ qua ôn'), findsNothing);
    }, _backend);
  });

  testWidgets('chuông chỉ hiện khi có thông báo chưa đọc', (tester) async {
    await http.runWithClient(() async {
      await _pumpWithData(tester, const Size(390, 1200), AppTheme.lightTheme, unread: 3);
      expect(find.byTooltip('Thông báo (có thông báo chưa đọc)'), findsOneWidget);
    }, _backend);
  });

  testWidgets('không có thông báo mới thì đầu trang không có chuông', (tester) async {
    await http.runWithClient(() async {
      await _pumpWithData(tester, const Size(390, 1200), AppTheme.lightTheme);
      expect(find.byTooltip('Thông báo (có thông báo chưa đọc)'), findsNothing);
    }, _backend);
  });

  // Theme dựng trong thân test: dựng ở `main()` là nạp font ngoài vùng test.
  for (final (name, theme) in [('sáng', () => AppTheme.lightTheme), ('tối', () => AppTheme.darkTheme)]) {
    for (final width in [360.0, 390.0, 1280.0]) {
      testWidgets('chế độ $name, rộng ${width.toInt()}: không chỗ nào tràn khung', (tester) async {
        await http.runWithClient(() async {
          final error = await _pumpWithData(tester, Size(width, 1800), theme());
          expect(error, isNull, reason: '$error');
        }, _backend);
      });
    }
  }

  testWidgets('mọi nút bấm trên Trang chủ có vùng chạm ≥ 44×44', (tester) async {
    await http.runWithClient(() async {
      await _pumpWithData(tester, const Size(360, 1800), AppTheme.lightTheme);
      final handle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(const MinimumTapTargetGuideline(
        size: Size(44, 44),
        link: 'https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum',
      )));
      handle.dispose();
    }, _backend);
  });

  testWidgets('nền màn và thẻ theo bảng màu dịu', (tester) async {
    await http.runWithClient(() async {
      await _pumpWithData(tester, const Size(390, 1200), AppTheme.lightTheme);
      final scaffold = tester.widget<Scaffold>(find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scaffold)));
      expect(scaffold.backgroundColor, AppColors.background);
    }, _backend);
  });
}
