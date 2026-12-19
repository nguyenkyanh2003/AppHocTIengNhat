import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/features/srs/models/srs_card.dart';
import 'package:apphoctiengnnhat/features/srs/models/srs_progress.dart';
import 'package:apphoctiengnnhat/features/srs/providers/srs_provider.dart';
import 'package:apphoctiengnnhat/features/srs/screens/srs_review_screen.dart';
import 'package:apphoctiengnnhat/features/srs/services/srs_service.dart';
import 'package:apphoctiengnnhat/features/srs/widgets/srs_answer_bar.dart';
import 'package:apphoctiengnnhat/features/streaks/providers/streak_provider.dart';

final _due = DateTime.utc(2026, 9, 19, 3);

SrsCard _card(String id, String word) => SrsCard.fromJson({
      '_id': 'p-$id',
      'item_id': id,
      'item_type': 'Vocabulary',
      'box': 1,
      'streak': 0,
      'next_review': _due.toIso8601String(),
      'item': {'_id': id, 'word': word, 'hiragana': 'なまえ', 'meaning': 'Tên', 'level': 'N5'},
    });

SrsCard _kanjiCard(String id) => SrsCard.fromJson({
      '_id': 'p-$id',
      'item_id': id,
      'item_type': 'Kanji',
      'box': 1,
      'streak': 0,
      'next_review': _due.toIso8601String(),
      'item': {
        '_id': id,
        'character': '学',
        'hanviet': 'học',
        'onyomi': ['ガク'],
        'kunyomi': ['まな.ぶ'],
        'meaning': 'Học, học tập',
        'level': 'N5',
        'examples': [
          {'word': '学生', 'hiragana': 'がくせい', 'meaning': 'Học sinh'},
        ],
      },
    });

SrsCard _questionCard(String id) => SrsCard.fromJson({
      '_id': 'p-$id',
      'item_id': id,
      'item_type': 'ExerciseQuestion',
      'box': 1,
      'streak': 0,
      'next_review': _due.toIso8601String(),
      'item': {
        '_id': id,
        'content': '「駅」 nghĩa là gì?',
        'level': 'N5',
        'exercise_title': 'Từ vựng bài 3',
        'explanation': '駅（えき）là nhà ga.',
        'answers': [
          {'_id': 'a1', 'content': 'Trường học', 'is_correct': false},
          {'_id': 'a2', 'content': 'Nhà ga', 'is_correct': true},
        ],
      },
    });

class _FakeSrsService extends SrsService {
  _FakeSrsService(this._batches);

  final List<List<SrsCard>> _batches;
  final List<bool> answers = [];
  final List<String?> dueTypes = [];

  @override
  Future<SrsBatch> fetchDue({
    List<String> excludeCardIds = const [],
    int limit = SrsService.defaultLimit,
    String? itemType,
  }) async {
    dueTypes.add(itemType);
    return SrsBatch(cards: _batches.isEmpty ? const [] : _batches.removeAt(0), limit: limit);
  }

  @override
  Future<int> fetchDueCount({String? itemType}) async => 1;

  @override
  Future<SrsStats> fetchStats({String? itemType}) async => SrsStats(
        totalCards: 1,
        dueCount: 0,
        byBox: const {1: 0, 2: 1, 3: 0, 4: 0, 5: 0},
        forecast: SrsForecast(next24h: 0, days: [
          for (var day = 0; day < 7; day++) (date: DateTime(2026, 9, 19 + day), count: day == 3 ? 1 : 0),
        ]),
      );

  @override
  Future<SrsProgress> review({
    required String itemId,
    required String itemType,
    required bool isCorrect,
    required DateTime expectedNextReview,
  }) async {
    answers.add(isCorrect);
    return SrsProgress(
      id: 'p-$itemId',
      itemId: itemId,
      itemType: itemType,
      box: 2,
      nextReview: _due.add(const Duration(days: 3)),
      streak: 1,
    );
  }
}

Future<_FakeSrsService> _pump(
  WidgetTester tester,
  Size size,
  List<List<SrsCard>> batches, {
  TextScaler textScaler = TextScaler.noScaling,
  Duration undoWindow = Duration.zero,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final service = _FakeSrsService(batches);
  final router = GoRouter(
    initialLocation: '/srs',
    routes: [
      GoRoute(path: '/srs', builder: (context, state) => const SrsReviewScreen()),
      GoRoute(path: '/review', builder: (context, state) => const Text('hub')),
    ],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SrsProvider(service: service, undoWindow: undoWindow)),
        ChangeNotifierProvider(create: (_) => StreakProvider()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

void main() {
  testWidgets('the answer is hidden until the card is flipped, then the self-grade buttons appear',
      (tester) async {
    final service = await _pump(tester, const Size(360, 740), [
      [_card('v1', '名前')],
    ]);

    expect(find.text('名前'), findsOneWidget);
    expect(find.text('Tên'), findsNothing);
    expect(find.text('Nhớ'), findsNothing);

    await tester.tap(find.text('Lật thẻ'));
    await tester.pumpAndSettle();
    expect(find.text('Tên'), findsOneWidget);

    await tester.tap(find.text('Nhớ'));
    await tester.pumpAndSettle();

    expect(service.answers, [true]);
    expect(find.text('Xong phiên ôn tập'), findsOneWidget);
    expect(find.text('Hộp 2'), findsOneWidget);
  });

  testWidgets('a kanji card shows the character first, then readings, meaning and an example', (tester) async {
    await _pump(tester, const Size(360, 740), [
      [_kanjiCard('k1')],
    ]);

    expect(find.text('学'), findsOneWidget);
    expect(find.text('Học, học tập'), findsNothing);

    await tester.tap(find.text('Lật thẻ'));
    await tester.pumpAndSettle();

    expect(find.text('Âm On'), findsOneWidget);
    expect(find.text('ガク'), findsOneWidget);
    expect(find.text('Âm Kun'), findsOneWidget);
    expect(find.text('まな.ぶ'), findsOneWidget);
    expect(find.text('HỌC'), findsOneWidget);
    expect(find.text('Học, học tập'), findsOneWidget);
    expect(find.text('学生（がくせい）'), findsOneWidget);
  });

  testWidgets('thẻ câu sai: mặt trước có đề và phương án nhưng không lộ đáp án, mặt sau có đáp án và lời giải',
      (tester) async {
    final service = await _pump(tester, const Size(360, 740), [
      [_questionCard('q1')],
    ]);

    expect(find.text('「駅」 nghĩa là gì?'), findsOneWidget);
    expect(find.text('Trường học'), findsOneWidget);
    expect(find.text('Nhà ga'), findsOneWidget);
    expect(find.text('Từ vựng bài 3'), findsOneWidget);
    expect(find.text('駅（えき）là nhà ga.'), findsNothing);
    expect(find.text('Đáp án đúng'), findsNothing);

    await tester.tap(find.text('Lật thẻ'));
    await tester.pumpAndSettle();

    expect(find.text('Trường học'), findsNothing);
    expect(find.text('Đáp án đúng'), findsOneWidget);
    expect(find.text('Nhà ga'), findsOneWidget);
    expect(find.text('駅（えき）là nhà ga.'), findsOneWidget);

    await tester.tap(find.text('Nhớ'));
    await tester.pumpAndSettle();
    expect(service.answers, [true]);
  });

  testWidgets('bộ lọc Câu sai chỉ lấy thẻ câu hỏi; không tràn ở 320 khi chữ gấp đôi', (tester) async {
    final service = await _pump(
      tester,
      const Size(320, 740),
      [
        [_card('v1', '名前')],
        [_questionCard('q1')],
      ],
      textScaler: const TextScaler.linear(2),
    );

    await tester.ensureVisible(find.text('Câu sai'));
    await tester.tap(find.text('Câu sai'));
    await tester.pumpAndSettle();

    expect(service.dueTypes, [null, 'ExerciseQuestion']);
    expect(find.text('「駅」 nghĩa là gì?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the type filter restarts the session with only kanji cards', (tester) async {
    final service = await _pump(tester, const Size(360, 740), [
      [_card('v1', '名前')],
      [_kanjiCard('k1')],
    ]);

    await tester.tap(find.text('Kanji'));
    await tester.pumpAndSettle();

    expect(service.dueTypes, [null, 'Kanji']);
    expect(find.text('学'), findsOneWidget);
  });

  testWidgets('with nothing due the screen says so instead of showing an empty card', (tester) async {
    await _pump(tester, const Size(1280, 800), []);

    expect(find.text('Không có thẻ nào đến hạn'), findsOneWidget);
    expect(find.text('Về trang ôn tập'), findsOneWidget);
  });

  testWidgets('the session bar says which card this is and moves on after a grade', (tester) async {
    await _pump(tester, const Size(360, 740), [
      [_card('v1', '名前'), _card('v2', '時間')],
    ]);

    expect(find.text('Thẻ 1 / 2'), findsOneWidget);

    await tester.tap(find.text('Lật thẻ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhớ'));
    await tester.pumpAndSettle();

    expect(find.text('Thẻ 2 / 2'), findsOneWidget);
  });

  testWidgets('space flips the card and the arrow keys grade it', (tester) async {
    final service = await _pump(tester, const Size(360, 740), [
      [_card('v1', '名前')],
    ]);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Tên'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(service.answers, [true]);
  });

  testWidgets('the grade buttons stay pinned in sight on a short screen', (tester) async {
    await _pump(tester, const Size(360, 560), [
      [_card('v1', '名前')],
    ]);

    await tester.tap(find.text('Lật thẻ'));
    await tester.pumpAndSettle();

    // Ghim nghĩa là nằm ngoài vùng cuộn, nên không cuộn đi đâu được...
    expect(
      find.ancestor(
          of: find.text('Nhớ'), matching: find.byType(SingleChildScrollView)),
      findsNothing,
    );
    // ...và vẫn ở trong khung nhìn của một máy thấp.
    expect(tester.getRect(find.text('Nhớ')).bottom, lessThanOrEqualTo(560));
  });

  testWidgets('phiên ôn không tràn ở bề rộng 320 khi phóng cỡ chữ gấp đôi', (tester) async {
    await _pump(
      tester,
      const Size(320, 800),
      [
        [_card('v1', '名前')],
      ],
      textScaler: const TextScaler.linear(2),
    );

    await tester.tap(find.text('Lật thẻ'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  group('hoàn tác', () {
    const window = Duration(seconds: 8);

    Future<void> flipAndGrade(WidgetTester tester, String grade) async {
      await tester.tap(find.text('Lật thẻ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(grade));
      await tester.pumpAndSettle();
    }

    testWidgets('chấm xong có nút hoàn tác; bấm thì thẻ quay lại đã lật, không gửi gì', (tester) async {
      final service = await _pump(tester, const Size(360, 740), [
        [_card('v1', '名前'), _card('v2', '時間')],
      ], undoWindow: window);

      await flipAndGrade(tester, 'Chưa nhớ');
      expect(find.text('Thẻ 2 / 2'), findsOneWidget);

      await tester.tap(find.text('Hoàn tác "Chưa nhớ"'));
      await tester.pumpAndSettle();
      expect(find.text('名前'), findsOneWidget);
      expect(find.text('Tên'), findsOneWidget, reason: 'thẻ quay lại ở mặt đã lật');
      expect(find.textContaining('Hoàn tác'), findsNothing);

      await tester.pump(window * 2);
      expect(service.answers, isEmpty);
    });

    testWidgets('Ctrl + Z hoàn tác; quá thời hạn thì lượt chấm được gửi và nút biến mất', (tester) async {
      final service = await _pump(tester, const Size(360, 740), [
        [_card('v1', '名前'), _card('v2', '時間')],
      ], undoWindow: window);

      await flipAndGrade(tester, 'Nhớ');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('Thẻ 1 / 2'), findsOneWidget);

      // Nhãn xác nhận của lượt trước vẫn nằm trong cây (đã mờ hẳn): bấm đúng nút chấm.
      await tester.tap(find.descendant(of: find.byType(SrsAnswerBar), matching: find.text('Nhớ')));
      await tester.pumpAndSettle();
      expect(find.text('Hoàn tác "Nhớ"'), findsOneWidget);
      await tester.pump(window);
      await tester.pumpAndSettle();
      expect(service.answers, [true]);
      expect(find.textContaining('Hoàn tác'), findsNothing);
    });

    testWidgets('thẻ cuối: tóm tắt vẫn cho hoàn tác, gửi xong thì hiện lịch ôn tuần tới', (tester) async {
      final service = await _pump(tester, const Size(360, 900), [
        [_card('v1', '名前')],
      ], undoWindow: window);

      await flipAndGrade(tester, 'Nhớ');
      expect(find.text('Xong phiên ôn tập'), findsOneWidget);
      expect(find.text('Hoàn tác "Nhớ"'), findsOneWidget);
      expect(find.text('Sắp tới'), findsNothing, reason: 'số liệu đọc sau khi lượt cuối đã gửi');

      await tester.pump(window);
      await tester.pumpAndSettle();
      expect(service.answers, [true]);
      expect(find.text('Sắp tới'), findsOneWidget);
      expect(find.text('24 giờ tới không có thẻ mới đến hạn.'), findsOneWidget);
      expect(find.bySemanticsLabel('Ngày mai: 0 thẻ'), findsOneWidget);
      expect(find.bySemanticsLabel('Thứ 3 22/9: 1 thẻ'), findsOneWidget);
    });

    testWidgets('nút hoàn tác và lịch ôn tuần tới không tràn ở bề rộng 320, chữ gấp đôi', (tester) async {
      await _pump(
        tester,
        const Size(320, 800),
        [
          [_card('v1', '名前'), _card('v2', '時間')],
        ],
        textScaler: const TextScaler.linear(2),
        undoWindow: window,
      );

      await flipAndGrade(tester, 'Chưa nhớ');
      expect(find.text('Hoàn tác "Chưa nhớ"'), findsOneWidget);
      await flipAndGrade(tester, 'Nhớ');
      await tester.pump(window);
      await tester.pumpAndSettle();
      expect(find.text('Sắp tới'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
