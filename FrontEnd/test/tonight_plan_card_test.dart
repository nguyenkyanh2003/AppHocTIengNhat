import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/home/providers/home_provider.dart';
import 'package:apphoctiengnnhat/features/home/services/home_service.dart';
import 'package:apphoctiengnnhat/features/home/widgets/tonight_plan_card.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana.dart';
import 'package:apphoctiengnnhat/features/kana/models/kana_progress.dart';
import 'package:apphoctiengnnhat/features/kana/services/kana_progress_service.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson_study_step.dart';

Lesson _lesson({int words = 0}) => Lesson.fromJson({
      '_id': 'l1',
      'title': 'Chào hỏi',
      'level': 'N5',
      'order': 1,
      'vocabularies': [for (var i = 0; i < words; i++) 'v$i'],
      'createdAt': '2026-09-01T00:00:00Z',
      'updatedAt': '2026-09-01T00:00:00Z',
    });

/// Thuộc mọi chữ của [rows] ở các loại chữ [scripts].
KanaProgress _learned(Iterable<KanaRow> rows, [List<KanaScript> scripts = const [KanaScript.hiragana]]) => KanaProgress({
      for (final row in rows)
        for (final kana in row.kana)
          for (final script in scripts) kana.of(script): KanaProgress.learnedStreak,
    });

class _FakeKana extends KanaProgressService {
  _FakeKana(this.progress);

  KanaProgress progress;
  final users = <String>[];

  @override
  Future<KanaProgress> load(String userKey) async {
    users.add(userKey);
    return progress;
  }
}

class _FakeHome extends HomeService {
  @override
  Future<HomeToday> loadToday({required String fallbackLevel, required String wordLevel, required DateTime today}) async =>
      (nextLesson: null, wordOfDay: null);
}

void main() {
  late List<String> opened;
  late int closed;

  setUp(() {
    opened = [];
    closed = 0;
  });

  Future<void> pumpCard(
    WidgetTester tester,
    TonightMode mode, {
    KanaProgress? kana,
    int dueCount = 0,
    Lesson? lesson,
  }) async {
    Widget page(String location) => Text('màn $location');
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: SingleChildScrollView(
              child: TonightPlanCard(
                mode: mode,
                period: 'Tối nay',
                dueCount: dueCount,
                lesson: lesson ?? _lesson(),
                kana: kana,
                onKanaClosed: () => closed++,
              ),
            ),
          ),
        ),
        for (final path in ['/kana', '/kana/practice', '/lessons/:id', '/roadmap'])
          GoRoute(
            path: path,
            builder: (context, state) {
              opened.add(state.uri.toString());
              return page(state.uri.toString());
            },
          ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router));
    await tester.pumpAndSettle();
  }

  group('thẻ người mới đọc tiến độ bảng chữ', () {
    testWidgets('chưa luyện chữ nào: mời học 5 chữ đầu tiên', (tester) async {
      await pumpCard(tester, TonightMode.newcomer, kana: const KanaProgress());

      expect(find.text('Học 5 chữ đầu tiên'), findsOneWidget);
    });

    testWidgets('đã thuộc hàng あ: mời học tiếp hàng か và mở đúng hàng đó', (tester) async {
      await pumpCard(tester, TonightMode.newcomer, kana: _learned(kanaRows.take(1)));

      expect(find.text('Học 5 chữ đầu tiên'), findsNothing);
      await tester.tap(find.text('Học tiếp hàng か'));
      await tester.pumpAndSettle();
      expect(opened, ['/kana/practice?script=hiragana&row=1']);

      // Luyện xong quay về: thẻ được báo để đọc lại tiến độ vừa luyện.
      GoRouter.of(tester.element(find.text('màn /kana/practice?script=hiragana&row=1'))).pop();
      await tester.pumpAndSettle();
      expect(closed, 1);
    });

    testWidgets('thuộc hết Hiragana thì sang hàng ア của Katakana', (tester) async {
      await pumpCard(tester, TonightMode.newcomer, kana: _learned(kanaRows));

      expect(find.text('Học tiếp hàng ア'), findsOneWidget);
    });

    testWidgets('thuộc cả hai bảng: nút chính vào bài học', (tester) async {
      await pumpCard(tester, TonightMode.newcomer, kana: _learned(kanaRows, KanaScript.values));

      await tester.tap(find.text('Vào Bài 1'));
      await tester.pumpAndSettle();
      expect(opened, ['/lessons/l1']);
    });
  });

  testWidgets('số phút của bài là ước lượng của chính bài đó, như ở Lộ trình', (tester) async {
    final short = _lesson(words: 4);
    final long = _lesson(words: 40);
    expect(estimateLessonMinutes(short), isNot(estimateLessonMinutes(long)));

    for (final lesson in [short, long]) {
      final minutes = estimateLessonMinutes(lesson);
      await pumpCard(tester, TonightMode.plan, dueCount: 30, lesson: lesson);

      expect(find.textContaining('từ vựng · ~$minutes phút'), findsOneWidget);
      expect(find.text('~${10 + minutes} phút'), findsOneWidget, reason: 'tổng = 30 thẻ ôn (10 phút) + bài');
    }
  });

  testWidgets('xong việc hôm nay: không hẹn ngày ôn khi Trang chủ không có lịch ôn', (tester) async {
    await pumpCard(tester, TonightMode.done);

    expect(find.text('Đủ mục tiêu XP, không còn thẻ đến hạn.'), findsOneWidget);
    expect(find.textContaining('ngày mai'), findsNothing);
  });

  test('Trang chủ đọc tiến độ bảng chữ của đúng tài khoản và đọc lại khi được báo', () async {
    final kana = _FakeKana(const KanaProgress());
    final provider = HomeProvider(service: _FakeHome(), kana: kana);

    await provider.load(userLevel: 'N5', userKey: 'u1');
    expect(provider.kanaProgress?.hasStarted, isFalse);

    kana.progress = _learned(kanaRows.take(1));
    await provider.refreshKana();
    expect(provider.kanaProgress?.resume(), (script: KanaScript.hiragana, row: 1));
    expect(kana.users, ['u1', 'u1']);

    provider.clear();
    expect(provider.kanaProgress, isNull, reason: 'đăng xuất thì không giữ tiến độ của người cũ');
  });
}
