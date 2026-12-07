import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../features/home/providers/home_provider.dart';
import '../features/achievements/providers/achievement_provider.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/exercise/providers/exercise_provider.dart';
import '../features/flashcards/providers/flashcard_provider.dart';
import '../features/grammar/providers/grammar_provider.dart';
import '../features/jlpt/providers/jlpt_exam_provider.dart';
import '../features/jlpt/providers/jlpt_practice_provider.dart';
import '../features/jlpt/providers/jlpt_provider.dart';
import '../features/kanji/providers/kanji_provider.dart';
import '../features/lessons/providers/course_path_provider.dart';
import '../features/lessons/providers/lesson_progress_provider.dart';
import '../features/lessons/providers/lesson_provider.dart';
import './localization/locale_provider.dart';
import './theme/theme_provider.dart';
import '../features/news/providers/news_provider.dart';
import '../features/notebook/providers/notebook_provider.dart';
import '../features/notifications/providers/achievement_announcer.dart';
import '../features/notifications/providers/notification_alerts.dart';
import '../features/notifications/providers/notification_provider.dart';
import '../features/progress/providers/progress_provider.dart';
import '../features/quests/providers/quest_provider.dart';
import '../features/reports/providers/report_provider.dart';
import '../features/settings/providers/settings_provider.dart';
import '../features/settings/services/alert_feedback.dart';
import '../features/srs/providers/srs_provider.dart';
import '../features/streaks/providers/streak_provider.dart';
import '../features/study_groups/providers/study_group_provider.dart';
import '../features/vocabulary/providers/vocabulary_provider.dart';
import '../features/vocabulary/providers/vocabulary_set_provider.dart';

List<SingleChildWidget> createAppProviders({ThemeMode initialThemeMode = ThemeMode.system}) => [
      ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
      // Một bản cài đặt cho cả app, theo người đang đăng nhập: màn Cài đặt và các
      // chỗ báo tin cùng đọc, đổi ở đâu có tác dụng ngay ở đó.
      // Không lười: tải ngay khi đăng nhập, để tin báo đầu tiên đã theo đúng cài đặt.
      ChangeNotifierProxyProvider<AuthProvider, SettingsProvider>(
        create: (_) => SettingsProvider(),
        update: (_, auth, settings) => settings!..syncUser(auth.user?.id),
        lazy: false,
      ),
      Provider(create: (_) => AlertFeedback()),
      ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ChangeNotifierProvider(create: (_) => ThemeProvider(initialThemeMode)),
      ChangeNotifierProvider(create: (_) => HomeProvider()),
      ChangeNotifierProvider(create: (_) => LessonProvider()),
      ChangeNotifierProvider(create: (_) => LessonProgressProvider()),
      ChangeNotifierProvider(create: (_) => CoursePathProvider()),
      ChangeNotifierProvider(create: (_) => VocabularyProvider()),
      ChangeNotifierProvider(create: (_) => VocabularySetProvider()),
      ChangeNotifierProvider(create: (_) => KanjiProvider()),
      ChangeNotifierProvider(create: (_) => ExerciseProvider()),
      ChangeNotifierProvider(create: (_) => StreakProvider()),
      // Nghe tổng XP: hoạt động nào tính vào nhiệm vụ cũng cho XP, nên XP đổi là
      // tiến độ nhiệm vụ có thể đã đổi.
      ChangeNotifierProxyProvider<StreakProvider, QuestProvider>(
        create: (_) => QuestProvider(),
        update: (_, streak, quests) => quests!..syncXp(streak.currentStreak?.totalXP),
      ),
      ChangeNotifierProvider(create: (_) => SrsProvider()),
      ChangeNotifierProvider(create: (_) => AchievementProvider()),
      ChangeNotifierProvider(create: (_) => ProgressProvider()),
      ChangeNotifierProvider(create: (_) => StudyGroupProvider()),
      ChangeNotifierProvider(create: (_) => NotebookProvider()),
      ChangeNotifierProvider(create: (_) => NewsProvider()),
      ChangeNotifierProvider(create: (_) => JLPTProvider()),
      ChangeNotifierProvider(create: (_) => JLPTExamProvider()),
      ChangeNotifierProvider(create: (_) => JLPTPracticeProvider()),
      ChangeNotifierProvider(create: (_) => GrammarProvider()),
      ChangeNotifierProvider(create: (_) => ReportProvider()),
      ChangeNotifierProvider(create: (_) => NotificationProvider()),
      // Không lười: phải nghe lệnh ghi ngay từ đầu, kể cả khi chưa màn nào đọc tới.
      ChangeNotifierProvider(create: (_) => AchievementAnnouncer(), lazy: false),
      ChangeNotifierProvider(create: (_) => NotificationAlerts()),
      ChangeNotifierProvider(create: (_) => FlashcardProvider()),
    ];
