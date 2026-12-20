import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/achievements/providers/achievement_provider.dart';
import '../../features/exercise/providers/exercise_provider.dart';
import '../../features/flashcards/providers/flashcard_provider.dart';
import '../../features/grammar/providers/grammar_provider.dart';
import '../../features/home/providers/home_provider.dart';
import '../../features/jlpt/providers/jlpt_exam_provider.dart';
import '../../features/jlpt/providers/jlpt_practice_provider.dart';
import '../../features/jlpt/providers/jlpt_provider.dart';
import '../../features/kanji/providers/kanji_provider.dart';
import '../../features/lessons/providers/course_path_provider.dart';
import '../../features/lessons/providers/lesson_progress_provider.dart';
import '../../features/lessons/providers/lesson_provider.dart';
import '../../features/listening/providers/listening_provider.dart';
import '../../features/news/providers/news_provider.dart';
import '../../features/notebook/providers/notebook_provider.dart';
import '../../features/notifications/providers/achievement_announcer.dart';
import '../../features/notifications/providers/notification_alerts.dart';
import '../../features/notifications/providers/notification_provider.dart';
import '../../features/progress/providers/progress_provider.dart';
import '../../features/quests/providers/quest_provider.dart';
import '../../features/reports/providers/report_provider.dart';
import '../../features/srs/providers/srs_provider.dart';
import '../../features/streaks/providers/streak_provider.dart';
import '../../features/vocabulary/providers/vocabulary_provider.dart';
import '../../features/vocabulary/providers/vocabulary_set_provider.dart';

/// Xoá trạng thái của phiên cũ trước khi đổi tài khoản.
class ProviderResetService {
  static void resetAllProviders(BuildContext context) {
    // Một số màn được dùng riêng, không có đủ provider của ứng dụng.
    // Nếu một provider gặp lỗi thì vẫn tiếp tục dọn các phần khác.
    void reset<T>(void Function(T) clear) {
      try {
        final provider = context.read<T?>();
        if (provider != null) clear(provider);
      } catch (error, stack) {
        FlutterError.reportError(FlutterErrorDetails(
          exception: error,
          stack: stack,
          context: ErrorDescription('khi dọn dữ liệu của $T'),
        ));
      }
    }

    reset<HomeProvider>((p) => p.clear());
    reset<LessonProvider>((p) => p.clear());
    reset<CoursePathProvider>((p) => p.clear());
    reset<LessonProgressProvider>((p) => p.clear());
    reset<VocabularyProvider>((p) => p.clear());
    reset<VocabularySetProvider>((p) => p.clear());
    reset<KanjiProvider>((p) => p.clear());
    reset<ExerciseProvider>((p) => p.clear());
    reset<QuestProvider>((p) => p.clear());
    reset<JLPTExamProvider>((p) => p.clear());
    reset<JLPTPracticeProvider>((p) => p.clear());
    reset<JLPTProvider>((p) => p.clear());
    reset<StreakProvider>((p) => p.clear());
    reset<SrsProvider>((p) => p.clear());
    reset<AchievementProvider>((p) => p.clear());
    reset<ProgressProvider>((p) => p.clear());
    reset<ListeningProvider>((p) => p.clear());
    reset<NotebookProvider>((p) => p.clear());
    reset<NotificationProvider>((p) => p.clear());
    reset<AchievementAnnouncer>((p) => p.clear());
    reset<NotificationAlerts>((p) => p.stop());
    reset<FlashcardProvider>((p) => p.clear());
    reset<NewsProvider>((p) => p.clear());
    reset<ReportProvider>((p) => p.clear());
    reset<GrammarProvider>((p) => p.clear());
  }
}
