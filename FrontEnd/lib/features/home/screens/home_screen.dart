import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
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

/// Trang chủ theo bản thiết kế Japanese Cozy (2026-12-08): lời chào kèm chuỗi
/// ngày, thẻ "việc tối nay" với đúng một nút chính (ôn trước, học sau), hai ô
/// mục tiêu XP và lộ trình, bốn lối tắt. Dưới nếp gấp là nhiệm vụ hôm nay, từ
/// mới hôm nay và tin tức.
///
/// Không có nút làm mới: kéo xuống để làm mới cả màn (kéo bằng chuột cũng được
/// trên web, để desktop không mất đường làm mới).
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
    final level = context.read<AuthProvider>().user?.currentLevel;
    await Future.wait([
      context.read<StreakProvider>().loadStreak(),
      context.read<HomeProvider>().load(userLevel: level),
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
            child: ContentPane(
              maxWidth: AppContentWidth.feed,
              padding: const EdgeInsets.fromLTRB(HomeLayout.gutter, 28, HomeLayout.gutter, HomeLayout.section),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HomeHeader(
                    name: name,
                    now: now,
                    level: next?.level ?? user?.currentLevel,
                    streakDays: streak?.currentStreak,
                    isNewcomer: mode == TonightMode.newcomer,
                    unreadNotifications: context.watch<NotificationProvider>().unreadCount,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TonightPlanCard(
                    mode: mode,
                    period: tonightPeriod(now),
                    dueCount: dueCount,
                    lesson: next?.lesson,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  HomeStatTiles(goal: streak?.dailyGoal, path: next),
                  const SizedBox(height: AppSpacing.lg),
                  const HomeShortcuts(),
                  const SizedBox(height: HomeLayout.section),
                  const DailyQuestCard(),
                  // Không có từ nào (lỗi mạng, trình độ chưa có từ) thì bỏ cả mục
                  // chứ không hiện một từ mẫu.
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
                ],
              ),
            ),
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
