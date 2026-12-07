import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/quests/models/daily_quests.dart';
import 'package:apphoctiengnnhat/features/quests/providers/quest_provider.dart';
import 'package:apphoctiengnnhat/features/quests/services/quest_service.dart';
import 'package:apphoctiengnnhat/features/quests/widgets/daily_quest_card.dart';
import 'package:apphoctiengnnhat/features/quests/widgets/quest_reward.dart';
import 'package:apphoctiengnnhat/features/streaks/providers/streak_provider.dart';

DailyQuests _quests({bool lessonDone = false, bool claimed = false}) => DailyQuests(
      day: '2026-12-03',
      quests: [
        DailyQuest(
            id: 'lesson_items', title: 'Học 5 mục trong bài', progress: lessonDone ? 5 : 3, goal: 5, completed: lessonDone),
        const DailyQuest(id: 'exercise', title: 'Làm 1 bài tập', progress: 1, goal: 1, completed: true),
        const DailyQuest(id: 'xp_goal', title: 'Đạt 20 XP hôm nay', progress: 20, goal: 20, completed: true),
      ],
      rewardXp: 20,
      allCompleted: lessonDone,
      claimed: claimed,
    );

class _FakeQuestService extends QuestService {
  _FakeQuestService(this.today$);

  DailyQuests Function() today$;
  Object? failToday;
  Object? failClaim;
  int todayCalls = 0;
  int claimCalls = 0;

  @override
  Future<DailyQuests> today() async {
    todayCalls++;
    if (failToday case final error?) throw error;
    return today$();
  }

  @override
  Future<QuestClaim> claim() async {
    claimCalls++;
    if (failClaim case final error?) throw error;
    return QuestClaim(quests: _quests(lessonDone: true, claimed: true), xpAwarded: 20);
  }
}

void main() {
  group('QuestProvider', () {
    test('tải thành công rồi lần tải lại hỏng vẫn giữ dữ liệu cũ', () async {
      final service = _FakeQuestService(_quests);
      final provider = QuestProvider(service: service);

      await provider.load();
      expect(provider.state.valueOrNull?.completedCount, 2);

      service.failToday = NetworkException('Mất mạng');
      await provider.load();
      expect(provider.state.hasData, isTrue);
    });

    test('lần tải đầu hỏng thì báo lỗi để thẻ hiện nút thử lại', () async {
      final service = _FakeQuestService(_quests)..failToday = NetworkException('Mất mạng');
      final provider = QuestProvider(service: service);

      await provider.load();
      expect(provider.state, isA<ViewFailure<DailyQuests>>());
    });

    test('nhận thưởng cập nhật trạng thái và đánh dấu để con dấu đóng một lần', () async {
      final provider = QuestProvider(service: _FakeQuestService(() => _quests(lessonDone: true)));
      await provider.load();

      expect(await provider.claim(), isNull);
      expect(provider.state.valueOrNull?.claimed, isTrue);
      expect(provider.justClaimed, isTrue);
      expect(provider.isClaiming, isFalse);
    });

    test('nhận thưởng hỏng trả câu báo lỗi, giữ nguyên trạng thái', () async {
      final service = _FakeQuestService(() => _quests(lessonDone: true))
        ..failClaim = ApiException('Hôm nay còn nhiệm vụ chưa xong.', statusCode: 409);
      final provider = QuestProvider(service: service);
      await provider.load();

      expect(await provider.claim(), 'Hôm nay còn nhiệm vụ chưa xong.');
      expect(provider.state.valueOrNull?.claimed, isFalse);
      expect(provider.justClaimed, isFalse);
    });

    test('tổng XP đổi sau lần đầu thì tải lại nhiệm vụ; lần đầu chỉ ghi nhớ', () async {
      final service = _FakeQuestService(_quests);
      final provider = QuestProvider(service: service);
      await provider.load();
      expect(service.todayCalls, 1);

      provider.syncXp(100);
      await Future<void>.delayed(Duration.zero);
      expect(service.todayCalls, 1, reason: 'lần đầu biết tổng XP không phải là XP vừa đổi');

      provider.syncXp(100);
      await Future<void>.delayed(Duration.zero);
      expect(service.todayCalls, 1);

      provider.syncXp(102);
      await Future<void>.delayed(Duration.zero);
      expect(service.todayCalls, 2);
    });

    test('đăng xuất xoá sạch, kể cả tổng XP đã nhớ', () async {
      final service = _FakeQuestService(_quests);
      final provider = QuestProvider(service: service);
      await provider.load();
      provider.syncXp(100);

      provider.clear();
      expect(provider.state, isA<ViewIdle<DailyQuests>>());
      provider.syncXp(500);
      await Future<void>.delayed(Duration.zero);
      expect(service.todayCalls, 1);
    });
  });

  group('DailyQuestCard', () {
    Future<_FakeQuestService> pump(WidgetTester tester, DailyQuests Function() today,
        {double width = 400, double textScale = 1}) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final service = _FakeQuestService(today);
      final provider = QuestProvider(service: service);
      await provider.load();

      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(create: (_) => StreakProvider()),
        ],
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
          routerConfig: GoRouter(routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  const Scaffold(body: SingleChildScrollView(child: DailyQuestCard())),
            ),
            GoRoute(path: '/roadmap', builder: (context, state) => const Text('màn lộ trình')),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      return service;
    }

    testWidgets('chưa xong: hiện ba nhiệm vụ, tiến độ và lời hứa phần thưởng', (tester) async {
      await pump(tester, _quests);

      expect(find.text('Nhiệm vụ hôm nay'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('Học 5 mục trong bài'), findsOneWidget);
      expect(find.text('3/5'), findsOneWidget);
      expect(find.text('Xong cả ba nhiệm vụ để nhận +20 XP'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('chạm một nhiệm vụ đi tới chỗ làm được nó', (tester) async {
      await pump(tester, _quests);

      await tester.tap(find.text('Học 5 mục trong bài'));
      await tester.pumpAndSettle();
      expect(find.text('màn lộ trình'), findsOneWidget);
    });

    testWidgets('xong cả ba: bấm nhận thì con dấu 済 thay chỗ nút', (tester) async {
      final service = await pump(tester, () => _quests(lessonDone: true));

      await tester.tap(find.text('Nhận +20 XP'));
      await tester.pumpAndSettle();

      expect(service.claimCalls, 1);
      expect(find.byType(QuestStamp), findsOneWidget);
      expect(find.text('Đã nhận +20 XP hôm nay. Mai có nhiệm vụ mới nhé!'), findsOneWidget);
      expect(find.text('Nhận +20 XP'), findsNothing);
    });

    testWidgets('hẹp 320 và chữ ×2 vẫn không tràn', (tester) async {
      await pump(tester, () => _quests(lessonDone: true), width: 320, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('Nhận +20 XP'), findsOneWidget);
    });
  });
}
