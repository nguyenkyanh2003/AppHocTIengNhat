import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/achievements/screens/achievement_screen.dart';
import '../../features/admin/screens/admin_achievement_management_screen.dart';
import '../../features/admin/screens/admin_analytics_screen.dart';
import '../../features/admin/screens/admin_content_management_screen.dart';
import '../../features/admin/screens/admin_dashboard_screen.dart';
import '../../features/admin/screens/admin_exercise_editor_screen.dart';
import '../../features/admin/screens/admin_exercise_list_screen.dart';
import '../../features/admin/screens/admin_report_management_screen.dart';
import '../../features/admin/screens/admin_transaction_screen.dart';
import '../../features/admin/screens/admin_user_management_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/change_password_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/google_signup_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/billing/screens/payment_screen.dart';
import '../../features/exercise/screens/exercise_detail_screen.dart';
import '../../features/exercise/screens/exercise_history_screen.dart';
import '../../features/exercise/screens/exercise_list_screen.dart';
import '../../features/exercise/screens/exercise_result_screen.dart';
import '../../features/flashcards/models/flashcard_deck.dart';
import '../../features/flashcards/screens/create_flashcard_deck_screen.dart';
import '../../features/flashcards/screens/edit_flashcard_card_screen.dart';
import '../../features/flashcards/screens/flashcard_deck_detail_screen.dart';
import '../../features/flashcards/screens/flashcard_deck_list_screen.dart';
import '../../features/flashcards/screens/flashcard_study_screen.dart';
import '../../features/goals/screens/learning_goals_screen.dart';
import '../../features/grammar/screens/grammar_detail_screen.dart';
import '../../features/grammar/screens/grammar_list_screen.dart';
import '../../features/grammar/screens/grammar_practice_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/jlpt/screens/jlpt_exam_screen.dart';
import '../../features/jlpt/screens/jlpt_list_screen.dart';
import '../../features/jlpt/screens/jlpt_practice_screen.dart';
import '../../features/hanviet/screens/hanviet_quiz_screen.dart';
import '../../features/kanji/screens/kanji_detail_screen.dart';
import '../../features/kanji/screens/kanji_handwriting_screen.dart';
import '../../features/kanji/screens/kanji_list_screen.dart';
import '../../features/kana/screens/kana_chart_screen.dart';
import '../../features/kana/screens/kana_practice_screen.dart';
import '../../features/kana/screens/kana_writing_screen.dart';
import '../../features/kanji/screens/kanji_writing_screen.dart';
import '../../features/lessons/screens/checkpoint_review_screen.dart';
import '../../features/lessons/screens/course_path_screen.dart';
import '../../features/lessons/screens/lesson_detail_screen.dart';
import '../../features/lessons/screens/lesson_list_screen.dart';
import '../../features/lessons/screens/lesson_study_screen.dart';
import '../../features/lessons/screens/lesson_transcript_editor_screen.dart';
import '../../features/news/screens/news_detail_screen.dart';
import '../../features/news/screens/news_list_screen.dart';
import '../../features/listening/screens/listening_list_screen.dart';
import '../../features/listening/screens/listening_session_screen.dart';
import '../../features/notebook/screens/notebook_detail_screen.dart';
import '../../features/notebook/screens/notebook_form_screen.dart';
import '../../features/notebook/screens/notebook_list_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/notifications/widgets/notification_alert_host.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/progress/screens/learning_history_screen.dart';
import '../../features/progress/screens/progress_dashboard_screen.dart';
import '../../features/progress/screens/user_statistics_screen.dart';
import '../../features/reports/screens/report_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/srs/screens/srs_review_screen.dart';
import '../../features/settings/screens/about_screen.dart';
import '../../features/settings/screens/export_screen.dart';
import '../../features/settings/screens/help_screen.dart';
import '../../features/settings/screens/notification_settings_screen.dart';
import '../../features/settings/screens/offline_mode_screen.dart';
import '../../features/settings/screens/privacy_policy_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/social/screens/friend_leaderboard_screen.dart';
import '../../features/streaks/screens/leaderboard_screen.dart';
import '../../features/streaks/screens/streak_calendar_screen.dart';
import '../../features/streaks/screens/streak_screen.dart';
import '../../features/streaks/widgets/streak_reminder_host.dart';
import '../../features/vocabulary/models/vocabulary.dart';
import '../../features/vocabulary/screens/vocabulary_detail_screen.dart';
import '../../features/vocabulary/screens/vocabulary_main_screen.dart';
import '../../features/vocabulary/screens/vocabulary_set_screen.dart';
import '../shell/app_shell.dart';
import '../shell/hub_screen.dart';
import 'open_popups.dart';
import 'router_status_screens.dart';

/// Cấu hình điều hướng của ứng dụng.
///
/// ## Vì sao không còn `Map<String, WidgetBuilder>`
///
/// Map cũ chỉ diễn đạt được "tên → widget". Nó không mang tham số URL, quyền
/// truy cập, shell điều hướng, redirect hay quan hệ cha–con — nên mọi thứ đó
/// trước đây phải nằm rải rác trong `onGenerateRoute` và trong từng screen.
/// Cấu hình dưới đây gom cả năm thứ về một chỗ.
///
/// ## Chiến lược URL
///
/// Giữ **hash URL** (mặc định của Flutter web, không gọi `usePathUrlStrategy`).
/// Backend dựng link đặt lại mật khẩu dạng `<base>/#/reset-password?token=...`
/// trong `user-auth.service.js`; bỏ dấu `#` sẽ làm hỏng mọi link đã gửi trong
/// email, nên đổi chiến lược phải sửa backend và cấu hình hosting cùng lúc.
abstract final class AppRouter {
  /// Các trang mở được khi chưa đăng nhập.
  static const publicPaths = {
    '/login',
    '/register',
    '/register/google',
    '/forgot-password',
    '/reset-password',
  };

  /// Trang ai cũng mở được, đã đăng nhập hay chưa: chính sách riêng tư phải đọc
  /// được trước khi đăng ký, và vẫn mở được từ Cài đặt sau khi đăng nhập.
  static const openPaths = {
    '/privacy',
    '/about',
  };

  /// Phần học thử không cần tài khoản: bảng chữ cái, luyện mặt chữ và tập viết.
  ///
  /// Chọn phần này vì nó không gọi API (nét chữ nằm trong app, tiến độ lưu trên
  /// máy) và là chặng đầu tiên của người mới. Khác [openPaths] ở chỗ khách mở
  /// ra thì không có menu chính: mọi lối trong menu đều cần tài khoản.
  static bool isGuestPath(String path) => path == '/kana' || path.startsWith('/kana/');

  /// Đường dẫn của mọi route có thể mở trực tiếp bằng URL.
  ///
  /// Dùng cho contract test. Route có tham số ghi ở dạng khuôn (`/kanji/:id`).
  static const contract = {
    // Xác thực và trạng thái
    '/splash',
    '/login',
    '/register',
    '/register/google',
    '/forgot-password',
    '/reset-password',
    '/forbidden',
    '/privacy',
    '/about',
    // Đích đến chính
    '/home',
    '/study',
    '/review',
    '/srs',
    '/progress',
    '/account',
    '/admin',
    // Học tập
    '/roadmap',
    '/roadmap/review',
    '/lessons',
    '/lessons/:id',
    '/lessons/:id/study',
    '/vocabulary',
    '/vocabulary/study',
    '/vocabulary/sets/:setId',
    '/vocabulary/:id',
    '/kanji',
    '/kanji/handwriting',
    '/kanji/:id',
    '/kanji/:id/write',
    '/kana',
    '/kana/practice',
    '/kana/:char/write',
    '/hanviet',
    '/grammar',
    '/grammar/practice',
    '/grammar/:id',
    '/exercise',
    '/exercise/result/:resultId',
    '/exercise/:id',
    '/exercise-history',
    '/jlpt',
    '/jlpt-practice',
    '/jlpt/:examId/exam',
    '/listening',
    '/listening/:trackId',
    '/news',
    '/news/:id',
    '/search',
    // Ôn tập
    '/flashcards',
    '/flashcards/new',
    '/flashcards/:deckId',
    '/flashcards/:deckId/study',
    '/flashcards/:deckId/cards/new',
    '/flashcards/:deckId/cards/:cardId/edit',
    '/streak',
    '/streak/calendar',
    '/achievements',
    '/notebook',
    '/notebook/new',
    '/notebook/:id',
    '/notebook/:id/edit',
    // Tiến độ
    '/learning-history',
    '/statistics',
    '/goals',
    '/leaderboard',
    '/friend-leaderboard',
    // Tài khoản
    '/profile',
    '/settings',
    '/notifications',
    '/notification-settings',
    '/offline-mode',
    '/export',
    '/payment',
    '/report',
    '/help',
    '/change-password',
    // Quản trị
    '/admin/dashboard',
    '/admin/users',
    '/admin/content',
    '/admin/exercises',
    '/admin/exercises/new',
    '/admin/exercises/:id',
    '/admin/reports',
    '/admin/achievements',
    '/admin/analytics',
    '/admin/transactions',
    '/admin/lessons/:id/transcript',
  };

  /// Quyết định chuyển hướng.
  ///
  /// Thứ tự các nhánh là có chủ đích:
  ///
  /// 1. **Chờ khôi phục phiên xong** trước mọi quyết định khác. Thiếu bước này
  ///    thì lần tải đầu luôn thấy `isAuthenticated == false` và đá người dùng
  ///    đã đăng nhập về `/login`.
  /// 2. Chưa đăng nhập → về `/login`, **mang theo đích ban đầu** trong `from`,
  ///    trừ phần học thử ([isGuestPath]).
  /// 3. Đã đăng nhập mà vào trang công khai → về `/home`, trừ
  ///    `/reset-password` (người đang đăng nhập vẫn có quyền đặt lại mật khẩu
  ///    bằng link trong email).
  /// 4. Thiếu quyền quản trị → `/forbidden`, không im lặng đá về `/home`.
  ///
  /// [location] là cả đường dẫn lẫn query (`/reset-password?token=…`): đích
  /// cất vào `from` phải giữ query, nếu không link đặt lại mật khẩu mở lúc app
  /// đang khôi phục phiên sẽ mất token. So khớp route chỉ dùng phần path.
  @visibleForTesting
  static String? resolveRedirect({
    required String location,
    required String? from,
    required bool sessionRestored,
    required bool isAuthenticated,
    required bool isAdmin,
  }) {
    final path = Uri.parse(location).path;
    if (!sessionRestored) {
      if (path == '/splash') return null;
      return Uri(
        path: '/splash',
        queryParameters: {'from': location},
      ).toString();
    }

    if (path == '/splash') {
      final internal = from != null && from.startsWith('/') && !from.startsWith('//');
      if (!internal || Uri.parse(from).path == '/splash') return '/home';
      return from;
    }

    if (openPaths.contains(path)) return null;

    final isPublic = publicPaths.contains(path);

    if (!isAuthenticated) {
      if (isPublic || isGuestPath(path)) return null;
      return Uri(
        path: '/login',
        queryParameters: {'from': location},
      ).toString();
    }

    // Đăng nhập xong: chính router đưa về trang định mở trước khi bị chặn.
    // Màn đăng nhập không tự `go` theo sau, vì nó đã bị gỡ khỏi cây route lúc
    // router chuyển trang (hai bên chạy đua, `GoRouterState.of` ném lỗi).
    if (isPublic && path != '/reset-password') return _returnTarget(from);

    if (path.startsWith('/admin') && !isAdmin) return '/forbidden';

    return null;
  }

  /// Trang quay về sau đăng nhập: chỉ đường dẫn trong app (`/…`, không phải
  /// `//host`) và không phải trang công khai; còn lại về trang chủ.
  static String _returnTarget(String? from) {
    final internal = from != null && from.startsWith('/') && !from.startsWith('//');
    if (!internal || publicPaths.contains(Uri.parse(from).path) || from == '/splash') return '/home';
    return from;
  }

  static GoRouter create(AuthProvider auth, {OpenPopups? popups}) {
    // Trang con mở bằng `push` (để nút Back của Android quay về được) vẫn hiện
    // đúng địa chỉ trên thanh URL của web. Mọi route đều mở thẳng được bằng URL
    // (xem [contract]), nên địa chỉ đó tải lại hay gửi cho người khác đều dùng được.
    GoRouter.optionURLReflectsImperativeAPIs = true;
    return GoRouter(
      initialLocation: '/home',
      observers: [if (popups != null) popups.observer()],
      // Router tồn tại ổn định và chỉ **tính lại redirect** khi trạng thái
      // đăng nhập đổi. Nó không bị dựng lại, nên cây điều hướng và vị trí cuộn
      // của từng nhánh vẫn còn nguyên sau khi đăng nhập hay đổi quyền.
      refreshListenable: auth,
      redirect: (context, state) => resolveRedirect(
        location: state.uri.toString(),
        from: state.uri.queryParameters['from'],
        sessionRestored: auth.sessionRestored,
        isAuthenticated: auth.isAuthenticated,
        isAdmin: auth.isAdmin,
      ),
      errorBuilder: (context, state) =>
          NotFoundScreen(location: state.uri.toString()),
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/forbidden',
          builder: (context, state) => const ForbiddenScreen(),
        ),

        // --- Xác thực: ngoài shell, không có thanh điều hướng chính ---
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/register/google',
          redirect: (context, state) => auth.pendingGoogleSignup == null ? '/login' : null,
          builder: (context, state) => const GoogleSignupScreen(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/reset-password',
          builder: (context, state) => ResetPasswordScreen(
            token: state.uri.queryParameters['token'],
          ),
        ),

        // --- Trang đọc mở được cả khi chưa đăng nhập ---
        GoRoute(
          path: '/privacy',
          builder: (context, state) => const PrivacyPolicyScreen(),
        ),
        GoRoute(
          path: '/about',
          builder: (context, state) => const AboutScreen(),
        ),

        // --- Phiên học và phiên thi: chiếm toàn khung, cố ý không có rail ---
        GoRoute(
          path: '/lessons/:id/study',
          // `?step=` mở thẳng một bước từ lộ trình ở màn chi tiết bài.
          builder: (context, state) => LessonStudyScreen(
            lessonId: state.pathParameters['id']!,
            initialStep:
                int.tryParse(state.uri.queryParameters['step'] ?? '') ?? 0,
          ),
        ),
        GoRoute(
          path: '/jlpt/:examId/exam',
          builder: (context, state) => JLPTExamScreen(
            examId: state.pathParameters['examId']!,
            title: state.uri.queryParameters['title'] ?? 'Đề thi JLPT',
          ),
        ),
        GoRoute(
          path: '/flashcards/:deckId/study',
          redirect: (context, state) {
            // Màn học thẻ cần đối tượng bộ thẻ. Mở thẳng URL này (F5, dán
            // link) thì không có gì để khôi phục, nên đưa về trang bộ thẻ —
            // nơi bấm "Học" một phát là vào lại được.
            if (state.extra is! FlashcardDeck) {
              return '/flashcards/${state.pathParameters['deckId']}';
            }
            return null;
          },
          builder: (context, state) =>
              FlashcardStudyScreen(flashcardDeck: state.extra as FlashcardDeck),
        ),
        // Phiên học thẻ dựng từ danh sách từ vựng đang lọc, không từ bộ thẻ.
        // Khai báo **trước** `ShellRoute` để không bị `/vocabulary/:id` bắt
        // nhầm "study" làm mã từ vựng.
        GoRoute(
          path: '/vocabulary/study',
          redirect: (context, state) =>
              state.extra is List<Vocabulary> ? null : '/vocabulary',
          builder: (context, state) => FlashcardStudyScreen(
            level: state.uri.queryParameters['level'],
            vocabularies: state.extra as List<Vocabulary>,
          ),
        ),

        // Phiên ôn và luyện: cùng luật với học bài và thi JLPT ở trên. Thanh tab
        // hiện ở phiên này mà ẩn ở phiên kia thì người học không đoán được bấm
        // tab có làm mất bài đang làm hay không. Khai báo **trước** `ShellRoute`
        // để `/grammar/practice` không bị `/grammar/:id` bắt nhầm (tương tự với
        // kana, bài tập). Rời phiên bằng nút quay lại của màn; mở thẳng bằng link
        // thì nút đó đưa về trang cha (AppScaffold).
        GoRoute(
          path: '/srs',
          builder: (context, state) => const SrsReviewScreen(),
        ),
        GoRoute(
          path: '/roadmap/review',
          builder: (context, state) => CheckpointReviewScreen.fromQuery(state.uri.queryParameters),
        ),
        GoRoute(
          path: '/hanviet',
          builder: (context, state) => const HanvietQuizScreen(),
        ),
        GoRoute(
          path: '/grammar/practice',
          builder: (context, state) => GrammarPracticeScreen.fromQuery(state.uri.queryParameters),
        ),
        GoRoute(
          path: '/kanji/:id/write',
          builder: (context, state) => KanjiWritingScreen(kanjiId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/kana/practice',
          builder: (context, state) => KanaPracticeScreen.fromQuery(state.uri.queryParameters),
        ),
        GoRoute(
          path: '/kana/:char/write',
          builder: (context, state) => KanaWritingScreen(character: state.pathParameters['char']!),
        ),
        GoRoute(
          path: '/exercise/:id',
          builder: (context, state) => ExerciseDetailScreen(exerciseId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/jlpt-practice',
          builder: (context, state) => const JLPTPracticeScreen(),
        ),
        GoRoute(
          path: '/listening/:trackId',
          builder: (context, state) => ListeningSessionScreen(trackId: state.pathParameters['trackId']!),
        ),

        // --- Mọi trang còn lại nằm trong shell điều hướng ---
        ShellRoute(
          observers: [if (popups != null) popups.observer()],
          // Nhắc học và báo thông báo mới chỉ chạy trong vùng đã đăng nhập,
          // cùng vòng đời với shell. Khách học thử chỉ thấy trang, không thấy menu.
          builder: (context, state, child) => auth.isAuthenticated
              ? StreakReminderHost(
                  child: NotificationAlertHost(
                    onOpenNotifications: () => context.push('/notifications'),
                    child: AppShell(child: child),
                  ),
                )
              : child,
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
            GoRoute(
              path: '/study',
              builder: (context, state) =>
                  const HubScreen(destinationPath: '/study'),
            ),
            GoRoute(
              path: '/review',
              builder: (context, state) =>
                  const HubScreen(destinationPath: '/review'),
            ),
            GoRoute(
              path: '/account',
              builder: (context, state) =>
                  const HubScreen(destinationPath: '/account'),
            ),
            GoRoute(
              path: '/admin',
              builder: (context, state) =>
                  const HubScreen(destinationPath: '/admin'),
            ),

            // Học tập
            GoRoute(
              path: '/roadmap',
              builder: (context, state) =>
                  CoursePathScreen(initialLevel: state.uri.queryParameters['level']),
            ),
            GoRoute(
              path: '/lessons',
              builder: (context, state) => const LessonListScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      LessonDetailScreen(lessonId: state.pathParameters['id']!),
                ),
              ],
            ),
            GoRoute(
              path: '/vocabulary',
              builder: (context, state) => const VocabularyMainScreen(),
              routes: [
                GoRoute(
                  path: 'sets/:setId',
                  builder: (context, state) => VocabularySetScreen(
                    setId: state.pathParameters['setId']!,
                  ),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) => VocabularyDetailScreen(
                    vocabularyId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/kanji',
              builder: (context, state) => const KanjiListScreen(),
              routes: [
                // Đặt trước `:id` để "handwriting" không bị bắt làm mã chữ.
                GoRoute(
                  path: 'handwriting',
                  builder: (context, state) => KanjiHandwritingScreen.fromQuery(state.uri.queryParameters),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      KanjiDetailScreen(kanjiId: state.pathParameters['id']!),
                ),
              ],
            ),
            // Bảng chữ cái hiragana/katakana: chặng mở đầu cho người chưa biết
            // chữ nào. Luyện mặt chữ theo hàng, tập viết bằng ô viết của Kanji.
            GoRoute(
              path: '/kana',
              builder: (context, state) => const KanaChartScreen(),
            ),
            GoRoute(
              path: '/grammar',
              builder: (context, state) => GrammarListScreen(
                level: state.uri.queryParameters['level'],
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) => GrammarDetailScreen(
                    grammarId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/exercise',
              builder: (context, state) => ExerciseListScreen(
                lessonId: state.uri.queryParameters['lessonId'],
                lessonTitle: state.uri.queryParameters['lessonTitle'],
              ),
              routes: [
                GoRoute(
                  path: 'result/:resultId',
                  builder: (context, state) => ExerciseResultScreen(
                    resultId: state.pathParameters['resultId']!,
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/exercise-history',
              builder: (context, state) => const ExerciseHistoryScreen(),
            ),
            GoRoute(
              path: '/jlpt',
              builder: (context, state) => const JLPTListScreen(),
            ),
            GoRoute(
              path: '/listening',
              builder: (context, state) => const ListeningListScreen(),
            ),
            GoRoute(
              path: '/news',
              builder: (context, state) => const NewsListScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      NewsDetailScreen(newsId: state.pathParameters['id']!),
                ),
              ],
            ),
            GoRoute(
              path: '/search',
              builder: (context, state) => const SearchScreen(),
            ),

            // Ôn tập
            GoRoute(
              path: '/flashcards',
              builder: (context, state) => const FlashcardDeckListScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (context, state) => CreateFlashcardDeckScreen(
                    parentId: state.uri.queryParameters['parent'],
                  ),
                ),
                GoRoute(
                  path: ':deckId',
                  builder: (context, state) => FlashcardDeckDetailScreen(
                    deckId: state.pathParameters['deckId']!,
                  ),
                  routes: [
                    GoRoute(
                      path: 'cards/new',
                      builder: (context, state) => EditFlashcardCardScreen(
                        deckId: state.pathParameters['deckId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'cards/:cardId/edit',
                      redirect: (context, state) => state.extra is FlashcardCard
                          ? null
                          : '/flashcards/${state.pathParameters['deckId']}',
                      builder: (context, state) => EditFlashcardCardScreen(
                        deckId: state.pathParameters['deckId']!,
                        card: state.extra as FlashcardCard,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            GoRoute(
              path: '/streak',
              builder: (context, state) => const StreakScreen(),
              routes: [
                GoRoute(
                  path: 'calendar',
                  builder: (context, state) => const StreakCalendarScreen(),
                ),
              ],
            ),
            GoRoute(
              path: '/achievements',
              builder: (context, state) => const AchievementScreen(),
            ),
            GoRoute(
              path: '/notebook',
              builder: (context, state) => const NotebookListScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (context, state) => const NotebookFormScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      NotebookDetailScreen(noteId: state.pathParameters['id']!),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) => NotebookFormScreen(
                        noteId: state.pathParameters['id'],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Tiến độ
            GoRoute(
              path: '/progress',
              builder: (context, state) => const ProgressDashboardScreen(),
            ),
            GoRoute(
              path: '/learning-history',
              builder: (context, state) => const LearningHistoryScreen(),
            ),
            GoRoute(
              path: '/statistics',
              builder: (context, state) => const UserStatisticsScreen(),
            ),
            GoRoute(
              path: '/goals',
              builder: (context, state) => const LearningGoalsScreen(),
            ),
            GoRoute(
              path: '/leaderboard',
              builder: (context, state) => const LeaderboardScreen(),
            ),
            GoRoute(
              path: '/friend-leaderboard',
              builder: (context, state) => const FriendLeaderboardScreen(),
            ),

            // Tài khoản
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
            GoRoute(
              path: '/notifications',
              builder: (context, state) => const NotificationsScreen(),
            ),
            GoRoute(
              path: '/notification-settings',
              builder: (context, state) => const NotificationSettingsScreen(),
            ),
            GoRoute(
              path: '/offline-mode',
              builder: (context, state) => const OfflineModeScreen(),
            ),
            GoRoute(
              path: '/export',
              builder: (context, state) => const ExportScreen(),
            ),
            GoRoute(
              path: '/payment',
              builder: (context, state) => const PaymentScreen(),
            ),
            GoRoute(
              path: '/report',
              builder: (context, state) => const ReportScreen(),
            ),
            GoRoute(
              path: '/help',
              builder: (context, state) => const HelpScreen(),
            ),
            GoRoute(
              path: '/change-password',
              builder: (context, state) => const ChangePasswordScreen(),
            ),

            // Quản trị
            GoRoute(
              path: '/admin/dashboard',
              builder: (context, state) => const AdminDashboardScreen(),
            ),
            GoRoute(
              path: '/admin/users',
              builder: (context, state) => const AdminUserManagementScreen(),
            ),
            GoRoute(
              path: '/admin/content',
              builder: (context, state) => const AdminContentManagementScreen(),
            ),
            GoRoute(
              path: '/admin/exercises',
              builder: (context, state) => const AdminExerciseListScreen(),
            ),
            GoRoute(
              path: '/admin/exercises/new',
              builder: (context, state) => const AdminExerciseEditorScreen(),
            ),
            GoRoute(
              path: '/admin/exercises/:id',
              builder: (context, state) => AdminExerciseEditorScreen(
                exerciseId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
              path: '/admin/reports',
              builder: (context, state) => const AdminReportManagementScreen(),
            ),
            GoRoute(
              path: '/admin/achievements',
              builder: (context, state) =>
                  const AdminAchievementManagementScreen(),
            ),
            GoRoute(
              path: '/admin/analytics',
              builder: (context, state) => const AdminAnalyticsScreen(),
            ),
            GoRoute(
              path: '/admin/transactions',
              builder: (context, state) => const AdminTransactionScreen(),
            ),
            GoRoute(
              path: '/admin/lessons/:id/transcript',
              builder: (context, state) => LessonTranscriptEditorScreen(
                lessonId: state.pathParameters['id']!,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
