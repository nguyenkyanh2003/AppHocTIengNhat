import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../auth/providers/auth_provider.dart';
import '../../news/providers/news_provider.dart';
import '../../news/widgets/news_carousel_widget.dart';
import '../../notifications/providers/achievement_announcer.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../quests/providers/quest_provider.dart';
import '../../quests/widgets/daily_quest_card.dart';
import '../../srs/providers/srs_provider.dart';
import '../../streaks/providers/streak_provider.dart';
import '../providers/home_provider.dart';
import '../../streaks/models/user_streak.dart';
import '../models/next_lesson.dart';
import '../widgets/home_header.dart';
import '../widgets/home_layout.dart';
import '../widgets/home_stat_tiles.dart';
import '../widgets/tonight_plan_card.dart';
import '../widgets/word_of_day_card.dart';

/// Trang chủ ưu tiên một việc học tiếp theo. Khi đủ rộng, mục tiêu và nhiệm
/// vụ nằm cạnh bài học để xem cùng lúc mà không phải cuộn.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _loadedUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Nạp lại khi đổi tài khoản; đăng xuất thì quên người dùng cũ.
    final auth = context.watch<AuthProvider>();
    final userId = auth.isAuthenticated ? auth.user?.id : null;
    if (userId == _loadedUserId) return;
    _loadedUserId = userId;
    if (userId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    final user = context.read<AuthProvider>().user;
    final level = user?.currentLevel;
    await Future.wait([
      context.read<StreakProvider>().loadStreak(),
      context.read<HomeProvider>().load(userLevel: level, userKey: user?.id),
      context.read<NotificationProvider>().refreshUnreadCount(),
      context.read<SrsProvider>().loadDueCount(),
      context.read<QuestProvider>().load(),
      // Huy hiệu nhận lúc app đang đóng (vd. tắt app ngay sau khi nộp bài).
      context.read<AchievementAnnouncer>().check(),
    ]);
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final news = context.read<NewsProvider>();
    await Future.wait([_load(), news.refresh()]);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final home = context.watch<HomeProvider>();
    final user = context.watch<AuthProvider>().user;
    final streak = context.watch<StreakProvider>().currentStreak;
    final due = context.watch<SrsProvider>().dueCount;
    final dueCount = due ?? 0;
    final now = DateTime.now();
    final fullName = user?.fullName?.trim();
    final name = fullName == null || fullName.isEmpty ? user?.username : fullName;
    final word = home.wordOfDay;
    final next = home.nextLesson.valueOrNull;
    final mode = tonightMode(streak: streak, next: next, dueCount: due);
    final header = HomeHeader(
      name: name,
      now: now,
      level: next?.level ?? user?.currentLevel,
      streakDays: streak?.currentStreak,
      unreadNotifications: context.watch<NotificationProvider>().unreadCount,
    );
    final card = TonightPlanCard(
      mode: mode,
      period: tonightPeriod(now),
      dueCount: dueCount,
      lesson: next?.lesson,
      kana: home.kanaProgress,
      onKanaClosed: home.refreshKana,
    );
    final Widget plan;
    if (home.nextLesson.isLoading && dueCount == 0) {
      plan = const PlanPlaceholder();
    } else if (home.nextLesson.errorOrNull != null) {
      plan = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorStateView(
            compact: true,
            message: 'Chưa tải được bài học tiếp theo.',
            onRetry: () => home.load(userLevel: user?.currentLevel, userKey: user?.id),
          ),
          const SizedBox(height: AppSpacing.md),
          card,
        ],
      );
    } else {
      plan = card;
    }
    final stats = HomeStatTiles(goal: streak?.dailyGoal, path: next);
    final shortcuts = HomeShortcuts(onKanaClosed: home.refreshKana);
    final extra = <Widget>[
      if (word.isLoading || word.valueOrNull != null) ...[
        const SizedBox(height: HomeLayout.section),
        HomeSectionHeader(title: l10n.wordOfDay, onSeeAll: () => context.push('/vocabulary')),
        if (word.valueOrNull case final value?) WordOfDayCard(word: value) else const WordOfDayPlaceholder(),
      ],
      NewsCarouselWidget(
        header: Padding(
          padding: const EdgeInsets.only(top: HomeLayout.section),
          child: HomeSectionHeader(title: l10n.latestNews, onSeeAll: () => context.push('/news')),
        ),
      ),
    ];

    return AppScaffold(
      title: l10n.appName,
      backgroundColor: colors.background,
      chromeless: true,
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: colors.primary,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {...PointerDeviceKind.values}),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: LayoutBuilder(builder: (context, constraints) {
              // Đo phần còn lại sau khi đã trừ thanh điều hướng.
              final wide = constraints.maxWidth >= HomeLayout.twoColumns;
              const gap = SizedBox(height: AppSpacing.lg);
              return ContentPane(
                maxWidth: wide ? HomeLayout.wideWidth : AppContentWidth.feed,
                padding: EdgeInsets.fromLTRB(HomeLayout.gutter, wide ? 32 : 14, HomeLayout.gutter, HomeLayout.section),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    SizedBox(height: wide ? AppSpacing.xl : AppSpacing.lg),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [plan, gap, shortcuts, ...extra],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xl),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [stats, gap, const DailyQuestCard()],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      plan, gap, stats, gap, shortcuts, gap, const DailyQuestCard(), ...extra,
                    ],
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Tình huống của Trang chủ, suy từ chuỗi ngày, lộ trình và số thẻ đến hạn.
///
/// Người mới: chưa có XP, chưa học bài nào, không có thẻ đến hạn. Xong hôm nay:
/// đủ mục tiêu XP và không còn thẻ đến hạn. Chưa tải xong thì coi như có việc,
/// để không chào "người mới" nhầm một người đã học lâu.
TonightMode tonightMode({required UserStreak? streak, required NextLesson? next, required int? dueCount}) {
  if (streak == null || next == null || dueCount == null) return TonightMode.plan;
  final fresh = streak.totalXP == 0 && streak.currentStreak == 0 && next.completedInLevel == 0 && !next.inProgress;
  if (fresh && dueCount == 0) return TonightMode.newcomer;
  if (streak.dailyGoal.reached && dueCount == 0) return TonightMode.done;
  return TonightMode.plan;
}

/// "Tối nay", "Sáng nay"… — chữ mở đầu thẻ việc hôm nay.
String tonightPeriod(DateTime now) => switch (now.hour) {
      >= 5 && < 11 => 'Sáng nay',
      >= 11 && < 13 => 'Trưa nay',
      >= 13 && < 18 => 'Chiều nay',
      _ => 'Tối nay',
    };
