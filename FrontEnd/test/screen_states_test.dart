import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apphoctiengnnhat/app/app_providers.dart';
import 'package:apphoctiengnnhat/app/localization/app_localizations.dart';
import 'package:apphoctiengnnhat/app/theme/app_theme.dart';
import 'package:apphoctiengnnhat/features/achievements/screens/achievement_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_achievement_management_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_analytics_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_content_management_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_dashboard_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_exercise_editor_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_exercise_list_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_report_management_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_transaction_screen.dart';
import 'package:apphoctiengnnhat/features/admin/screens/admin_user_management_screen.dart';
import 'package:apphoctiengnnhat/features/exercise/screens/exercise_detail_screen.dart';
import 'package:apphoctiengnnhat/features/exercise/screens/exercise_history_screen.dart';
import 'package:apphoctiengnnhat/features/exercise/screens/exercise_list_screen.dart';
import 'package:apphoctiengnnhat/features/flashcards/screens/flashcard_deck_detail_screen.dart';
import 'package:apphoctiengnnhat/features/flashcards/screens/flashcard_deck_list_screen.dart';
import 'package:apphoctiengnnhat/features/goals/screens/learning_goals_screen.dart';
import 'package:apphoctiengnnhat/features/grammar/screens/grammar_detail_screen.dart';
import 'package:apphoctiengnnhat/features/grammar/screens/grammar_list_screen.dart';
import 'package:apphoctiengnnhat/features/grammar/screens/grammar_practice_screen.dart';
import 'package:apphoctiengnnhat/features/jlpt/screens/jlpt_exam_screen.dart';
import 'package:apphoctiengnnhat/features/jlpt/screens/jlpt_list_screen.dart';
import 'package:apphoctiengnnhat/features/jlpt/screens/jlpt_practice_screen.dart';
import 'package:apphoctiengnnhat/features/hanviet/screens/hanviet_quiz_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_detail_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_writing_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_list_screen.dart';
import 'package:apphoctiengnnhat/features/kanji/screens/kanji_handwriting_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/course_path_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/lesson_detail_screen.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/lesson_list_screen.dart';
import 'package:apphoctiengnnhat/features/listening/screens/listening_list_screen.dart';
import 'package:apphoctiengnnhat/features/listening/screens/listening_session_screen.dart';
import 'package:apphoctiengnnhat/features/news/screens/news_detail_screen.dart';
import 'package:apphoctiengnnhat/features/news/screens/news_list_screen.dart';
import 'package:apphoctiengnnhat/features/notebook/screens/notebook_detail_screen.dart';
import 'package:apphoctiengnnhat/features/notebook/screens/notebook_list_screen.dart';
import 'package:apphoctiengnnhat/features/notifications/screens/notifications_screen.dart';
import 'package:apphoctiengnnhat/features/progress/screens/learning_history_screen.dart';
import 'package:apphoctiengnnhat/features/progress/screens/progress_dashboard_screen.dart';
import 'package:apphoctiengnnhat/features/progress/screens/user_statistics_screen.dart';
import 'package:apphoctiengnnhat/features/reports/screens/my_reports_screen.dart';
import 'package:apphoctiengnnhat/features/settings/screens/notification_settings_screen.dart';
import 'package:apphoctiengnnhat/features/srs/screens/srs_review_screen.dart';
import 'package:apphoctiengnnhat/features/streaks/screens/leaderboard_screen.dart';
import 'package:apphoctiengnnhat/features/streaks/screens/streak_calendar_screen.dart';
import 'package:apphoctiengnnhat/features/streaks/screens/streak_screen.dart';
import 'package:apphoctiengnnhat/features/vocabulary/screens/vocabulary_detail_screen.dart';
import 'package:apphoctiengnnhat/features/vocabulary/screens/vocabulary_main_screen.dart';
import 'package:apphoctiengnnhat/features/vocabulary/screens/vocabulary_set_screen.dart';
import 'package:apphoctiengnnhat/shared/widgets/async_view.dart';

const _id = '507f1f77bcf86cd799439011';

/// Mọi màn tải dữ liệu từ server. Thêm màn mới vào đây để nó được kiểm cả ba
/// trạng thái; màn thuần biểu mẫu thì không thuộc danh sách này.
final Map<String, Widget Function()> _lists = {
  'lộ trình': () => const CoursePathScreen(),
  'bài học': () => const LessonListScreen(),
  'từ vựng': () => const VocabularyMainScreen(),
  'kanji': () => const KanjiListScreen(),
  'viết tay tìm kanji': () => const KanjiHandwritingScreen(level: 'N5'),
  'đoán nghĩa qua Hán Việt': () => const HanvietQuizScreen(),
  'ngữ pháp': () => const GrammarListScreen(),
  'điền mẫu ngữ pháp': () => const GrammarPracticeScreen(level: 'N5'),
  'bài tập': () => const ExerciseListScreen(),
  'lịch sử làm bài': () => const ExerciseHistoryScreen(),
  'đề JLPT': () => const JLPTListScreen(),
  'luyện nhanh JLPT': () => const JLPTPracticeScreen(),
  'tin tức': () => const NewsListScreen(),
  'thành tích': () => const AchievementScreen(),
  'bộ thẻ': () => const FlashcardDeckListScreen(),
  'sổ tay': () => const NotebookListScreen(),
  'luyện nghe': () => const ListeningListScreen(),
  'bảng xếp hạng': () => const LeaderboardScreen(),
  'thông báo': () => const NotificationsScreen(),
  'báo cáo của tôi': () => const MyReportsScreen(),
  'mục tiêu': () => const LearningGoalsScreen(),
  'quản trị người dùng': () => const AdminUserManagementScreen(),
  'quản trị báo cáo': () => const AdminReportManagementScreen(),
  'quản trị thành tích': () => const AdminAchievementManagementScreen(),
  'quản trị giao dịch': () => const AdminTransactionScreen(),
  'quản trị bài tập': () => const AdminExerciseListScreen(),
  'quản trị nội dung': () => const AdminContentManagementScreen(),
};

final Map<String, Widget Function()> _details = {
  'chi tiết bài học': () => const LessonDetailScreen(lessonId: _id),
  'chi tiết từ vựng': () => const VocabularyDetailScreen(vocabularyId: _id),
  'bộ từ vựng': () => const VocabularySetScreen(setId: _id),
  'chi tiết kanji': () => const KanjiDetailScreen(kanjiId: _id),
  'luyện viết kanji': () => const KanjiWritingScreen(kanjiId: _id),
  'chi tiết ngữ pháp': () => const GrammarDetailScreen(grammarId: _id),
  'làm bài tập': () => const ExerciseDetailScreen(exerciseId: _id),
  'làm đề JLPT': () => const JLPTExamScreen(examId: _id, title: 'Đề thử'),
  'chi tiết tin tức': () => const NewsDetailScreen(newsId: _id),
  'chi tiết bộ thẻ': () => const FlashcardDeckDetailScreen(deckId: _id),
  'chi tiết ghi chú': () => const NotebookDetailScreen(noteId: _id),
  'bài nghe': () => const ListeningSessionScreen(trackId: 'x16-1'),
  'ôn tập SRS': () => const SrsReviewScreen(),
  'lịch học': () => const StreakCalendarScreen(),
  'chuỗi ngày': () => const StreakScreen(),
  'tiến độ': () => const ProgressDashboardScreen(),
  'lịch sử học': () => const LearningHistoryScreen(),
  'thống kê chi tiết': () => const UserStatisticsScreen(),
  'quản trị tổng quan': () => const AdminDashboardScreen(),
  'soạn bài tập': () => const AdminExerciseEditorScreen(exerciseId: _id),
  'quản trị thống kê': () => const AdminAnalyticsScreen(),
  'cài đặt thông báo': () => const NotificationSettingsScreen(),
};

const _json = {'content-type': 'application/json; charset=utf-8'};

/// Danh sách rỗng theo response contract: `{ data, total }` và phân trang.
final _emptyBody = jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 20, 'totalPages': 0});

/// Tài nguyên rỗng có hình dạng riêng (một object trong `data`).
final _emptyBodies = {
  '/api/streak/leaderboard': jsonEncode({
    'data': {'leaderboard': [], 'user_rank': null},
  }),
  '/api/achievement/my-achievements': jsonEncode({
    'data': {'earned': [], 'locked': [], 'total': 0, 'completed': 0},
  }),
  '/api/users/admin/stats': jsonEncode({
    'data': {'totalUsers': 0, 'byRole': [], 'byStatus': [], 'byLevel': [], 'recentUsers': [], 'activeUsers': []},
  }),
  '/api/transactions/admin/stats': jsonEncode({
    'data': {'total': 0, 'byStatus': [], 'revenue': 0},
  }),
  '/api/report/admin/stats': jsonEncode({
    'data': {'total': 0, 'byStatus': [], 'byType': [], 'byPriority': [], 'recentReports': [], 'avgResolutionTimeHours': 0},
  }),
};

/// Phản hồi rỗng của đúng endpoint được gọi.
http.Response _empty(http.Request request) =>
    http.Response(_emptyBodies[request.url.path] ?? _emptyBody, 200, headers: _json);

/// Mất kết nối theo đúng cách trình duyệt báo: thông báo có cả tên exception
/// và địa chỉ máy chủ, không cái nào được phép lọt lên giao diện.
http.Client _unreachable() => MockClient((request) async =>
    throw http.ClientException('Failed to fetch', request.url));

Widget _app(Widget screen) => MultiProvider(
      providers: createAppProviders(),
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
        routerConfig: GoRouter(
          routes: [GoRoute(path: '/', builder: (context, state) => screen)],
        ),
      ),
    );

/// Không dùng `pumpAndSettle`: vòng xoay chạy mãi sẽ làm test treo thay vì báo
/// đúng lỗi "màn kẹt ở trạng thái tải".
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i += 1) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void _expectNoRawError(WidgetTester tester) {
  for (final raw in [
    'ClientException',
    'Exception:',
    'localhost',
    'Failed to fetch'
  ]) {
    expect(find.textContaining(raw), findsNothing,
        reason: 'Lộ chuỗi kỹ thuật "$raw" lên giao diện');
  }
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('máy chủ không kết nối được', () {
    for (final MapEntry(key: name, value: build)
        in {..._lists, ..._details}.entries) {
      testWidgets(
          '$name: báo lỗi kèm nút thử lại, không hiện như danh sách rỗng',
          (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(build()));
          await _settle(tester);

          expect(find.byType(CircularProgressIndicator), findsNothing,
              reason: 'Kẹt ở vòng xoay');
          expect(find.byType(EmptyStateView), findsNothing,
              reason: 'Lỗi mạng bị hiện thành "chưa có dữ liệu"');
          expect(find.byType(ErrorStateView), findsWidgets);
          expect(find.text('Thử lại'), findsWidgets);
          _expectNoRawError(tester);
        }, _unreachable);
      });
    }
  });

  group('dữ liệu rỗng', () {
    for (final MapEntry(key: name, value: build) in _lists.entries) {
      testWidgets('$name: hiện trạng thái rỗng, không hiện lỗi',
          (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(build()));
          await _settle(tester);

          expect(find.byType(CircularProgressIndicator), findsNothing,
              reason: 'Kẹt ở vòng xoay');
          expect(find.byType(ErrorStateView), findsNothing);
          expect(find.byType(EmptyStateView), findsWidgets);
          _expectNoRawError(tester);
        },
            () => MockClient((request) async => _empty(request)));
      });
    }
  });

  group('khuôn màn rỗng có nút tạo', () {
    // Một nút tạo ngay dưới lời giải thích; không nút nổi trùng việc, không ô
    // tìm/lọc khi chưa có gì để tìm (AsyncView.emptyAction).
    for (final (name, build, action) in [
      ('sổ tay', () => const NotebookListScreen(), 'Tạo ghi chú đầu tiên'),
      ('bộ thẻ', () => const FlashcardDeckListScreen(), 'Tạo bộ thẻ đầu tiên'),
      ('cột mốc', () => const LearningGoalsScreen(), 'Đặt cột mốc đầu tiên'),
    ]) {
      testWidgets('$name: một nút "$action", không nút nổi, không tìm/lọc', (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(build()));
          await _settle(tester);

          expect(find.text(action), findsOneWidget);
          expect(find.byType(FloatingActionButton), findsNothing);
          expect(find.byTooltip('Tìm ghi chú'), findsNothing);
          expect(find.byTooltip('Lọc theo loại'), findsNothing);
        }, () => MockClient((request) async => _empty(request)));
      });
    }
  });

  group('nút thử lại', () {
    for (final MapEntry(key: name, value: build) in _lists.entries) {
      testWidgets('$name: có mạng trở lại thì bấm thử lại là hết lỗi',
          (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        var online = false;
        final client = MockClient((request) async {
          if (!online) {
            throw http.ClientException('Failed to fetch', request.url);
          }
          return _empty(request);
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(build()));
          await _settle(tester);

          online = true;
          await tester.tap(find.text('Thử lại').first);
          await _settle(tester);

          expect(find.byType(ErrorStateView), findsNothing);
          expect(find.byType(EmptyStateView), findsWidgets);
        }, () => client);
      });
    }
  });
}
