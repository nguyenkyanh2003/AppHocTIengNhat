import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/home/providers/home_provider.dart';
import '../../features/lessons/providers/course_path_provider.dart';
import '../../features/lessons/providers/lesson_provider.dart';
import '../../features/lessons/providers/lesson_progress_provider.dart';
import '../../features/vocabulary/providers/vocabulary_provider.dart';
import '../../features/kanji/providers/kanji_provider.dart';
import '../../features/exercise/providers/exercise_provider.dart';
import '../../features/srs/providers/srs_provider.dart';
import '../../features/streaks/providers/streak_provider.dart';
import '../../features/achievements/providers/achievement_provider.dart';
import '../../features/progress/providers/progress_provider.dart';
import '../../features/listening/providers/listening_provider.dart';
import '../../features/notebook/providers/notebook_provider.dart';
import '../../features/notifications/providers/achievement_announcer.dart';
import '../../features/notifications/providers/notification_provider.dart';
import '../../features/quests/providers/quest_provider.dart';
import '../../features/jlpt/providers/jlpt_exam_provider.dart';

/// Service để reset tất cả providers khi logout
class ProviderResetService {
  static void resetAllProviders(BuildContext context) {
    // Reset từng provider về state ban đầu
    try {
      context.read<HomeProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting HomeProvider: $e');
    }

    try {
      context.read<LessonProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting LessonProvider: $e');
    }

    try {
      context.read<CoursePathProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting CoursePathProvider: $e');
    }

    try {
      context.read<LessonProgressProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting LessonProgressProvider: $e');
    }

    try {
      context.read<VocabularyProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting VocabularyProvider: $e');
    }

    try {
      context.read<KanjiProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting KanjiProvider: $e');
    }

    try {
      context.read<ExerciseProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting ExerciseProvider: $e');
    }

    try {
      context.read<QuestProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting QuestProvider: $e');
    }

    // Bài thi làm dở lưu nháp trên máy: người đăng nhập sau không được thấy.
    try {
      context.read<JLPTExamProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting JLPTExamProvider: $e');
    }

    try {
      context.read<StreakProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting StreakProvider: $e');
    }

    try {
      context.read<SrsProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting SrsProvider: $e');
    }

    try {
      context.read<AchievementProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting AchievementProvider: $e');
    }

    try {
      context.read<ProgressProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting ProgressProvider: $e');
    }

    try {
      context.read<ListeningProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting ListeningProvider: $e');
    }

    try {
      context.read<NotebookProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting NotebookProvider: $e');
    }

    try {
      context.read<NotificationProvider>().clear();
    } catch (e) {
      debugPrint('Error resetting NotificationProvider: $e');
    }

    try {
      context.read<AchievementAnnouncer>().clear();
    } catch (e) {
      debugPrint('Error resetting AchievementAnnouncer: $e');
    }

    debugPrint('✅ All providers reset successfully');
  }
}
