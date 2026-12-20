import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:apphoctiengnnhat/app/router/app_router.dart';
import 'package:apphoctiengnnhat/features/auth/providers/auth_provider.dart';

/// Gom mọi đường dẫn khai báo trong cây route, nối path cha vào path con.
Set<String> declaredPaths(List<RouteBase> routes, [String parent = '']) {
  final paths = <String>{};
  for (final route in routes) {
    var prefix = parent;
    if (route is GoRoute) {
      final base = parent == '/' ? '' : parent;
      prefix = route.path.startsWith('/') ? route.path : '$base/${route.path}';
      paths.add(prefix);
    }
    paths.addAll(declaredPaths(route.routes, prefix));
  }
  return paths;
}

void main() {
  group('contract đường dẫn', () {
    test('tập đường dẫn công khai giữ nguyên', () {
      expect(AppRouter.contract, {
        '/splash',
        '/login',
        '/register',
        '/register/google',
        '/forgot-password',
        '/reset-password',
        '/forbidden',
        '/privacy',
        '/about',
        '/home',
        '/study',
        '/review',
        '/srs',
        '/progress',
        '/account',
        '/admin',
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
        '/learning-history',
        '/statistics',
        '/goals',
        '/leaderboard',
        '/friend-leaderboard',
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
      });
    });

    test('mọi trang công khai đều nằm trong contract', () {
      expect(AppRouter.contract.containsAll(AppRouter.publicPaths), isTrue);
    });

    test('contract khớp đúng cây route thật', () {
      // Không để `contract` thành một danh sách chép tay trôi khỏi code: so
      // trực tiếp với đường dẫn mà `GoRouter` đang khai báo.
      final router = AppRouter.create(AuthProvider());
      addTearDown(router.dispose);
      expect(
        declaredPaths(router.configuration.routes),
        AppRouter.contract,
      );
    });

    test('phiên học, ôn, luyện và thi chiếm toàn khung: nằm ngoài shell', () {
      // Thanh tab hiện ở phiên này mà ẩn ở phiên kia thì người học không đoán
      // được bấm tab có làm mất bài đang làm không. Mọi phiên cùng một luật.
      final router = AppRouter.create(AuthProvider());
      addTearDown(router.dispose);
      RouteMatchList match(String location) => router.configuration.findMatch(Uri.parse(location));
      bool inShell(String location) => match(location).matches.first is ShellRouteMatch;

      for (final session in [
        '/lessons/1/study',
        '/jlpt/1/exam',
        '/flashcards/1/study',
        '/srs',
        '/roadmap/review',
        '/hanviet',
        '/grammar/practice',
        '/kanji/1/write',
        '/kana/practice',
        '/kana/あ/write',
        '/exercise/1',
        '/jlpt-practice',
        '/listening/1',
      ]) {
        expect(match(session).matches, isNotEmpty, reason: session);
        expect(inShell(session), isFalse, reason: '$session là một phiên, không có thanh tab');
      }

      // Trang cùng tiền tố vẫn ở trong shell, không bị route phiên bắt nhầm.
      for (final page in [
        '/roadmap',
        '/grammar',
        '/grammar/1',
        '/kanji/1',
        '/kanji/handwriting',
        '/kana',
        '/exercise',
        '/exercise/result/1',
        '/listening',
      ]) {
        expect(match(page).matches, isNotEmpty, reason: page);
        expect(inShell(page), isTrue, reason: '$page là trang thường, có thanh tab');
      }
      expect(match('/exercise/result/1').fullPath, '/exercise/result/:resultId');
      expect(match('/grammar/practice').fullPath, '/grammar/practice');
    });

    test('trang mở bằng push vẫn hiện đúng địa chỉ trên thanh URL của web', () {
      // Trang hub mở mục con bằng `push` để nút Back của Android quay về được.
      // Mặc định go_router không đổi URL khi `push`: tải lại trang thì về hub.
      final router = AppRouter.create(AuthProvider());
      addTearDown(router.dispose);
      expect(GoRouter.optionURLReflectsImperativeAPIs, isTrue);
    });

    test('các lối vào từng chết nay đã có route', () {
      // `/news`, `/streak` và giao dịch được gọi từ menu trang chủ nhưng
      // trước đây không khai báo, nên rơi vào trang "đang phát triển" dù màn
      // hình có thật. (Nhóm học đã gỡ, thay bằng Luyện nghe — 2026-12-09.)
      expect(AppRouter.contract, containsAll(['/news', '/streak', '/listening']));
      expect(AppRouter.contract, contains('/admin/transactions'));
    });
  });

  group('redirect', () {
    String? redirect({
      required String location,
      String? from,
      bool sessionRestored = true,
      bool isAuthenticated = true,
      bool isAdmin = false,
    }) =>
        AppRouter.resolveRedirect(
          location: location,
          from: from,
          sessionRestored: sessionRestored,
          isAuthenticated: isAuthenticated,
          isAdmin: isAdmin,
        );

    test('chờ khôi phục phiên xong mới quyết định', () {
      expect(
        redirect(
          location: '/vocabulary',
          sessionRestored: false,
          isAuthenticated: false,
        ),
        '/splash?from=%2Fvocabulary',
      );
    });

    test('đang ở splash mà chưa khôi phục xong thì đứng yên', () {
      expect(
        redirect(location: '/splash', sessionRestored: false),
        isNull,
      );
    });

    test('khôi phục xong thì splash trả về đúng đích ban đầu', () {
      expect(
        redirect(location: '/splash', from: '/vocabulary'),
        '/vocabulary',
      );
    });

    test('link đặt lại mật khẩu mở lúc đang khôi phục phiên vẫn giữ token', () {
      // Mở link email khi app còn ở splash: đích cất vào `from` phải mang cả
      // query, nếu không màn đặt lại mật khẩu báo "Link không hợp lệ".
      final toSplash = redirect(
        location: '/reset-password?token=abc123',
        sessionRestored: false,
        isAuthenticated: false,
      )!;
      final from = Uri.parse(toSplash).queryParameters['from'];
      expect(from, '/reset-password?token=abc123');
      expect(redirect(location: toSplash, from: from), '/reset-password?token=abc123');
      expect(redirect(location: '/reset-password?token=abc123', isAuthenticated: false), isNull);
      expect(redirect(location: '/reset-password?token=abc123'), isNull);
    });

    test('chưa đăng nhập thì đích cất vào login giữ cả query', () {
      expect(
        redirect(location: '/vocabulary?level=N3', isAuthenticated: false),
        '/login?from=%2Fvocabulary%3Flevel%3DN3',
      );
    });

    test('khách học thử mở được bảng chữ cái và hai phiên của nó, không gì khác', () {
      for (final path in ['/kana', '/kana/practice?script=katakana&row=0', '/kana/%E3%81%82/write']) {
        expect(redirect(location: path, isAuthenticated: false), isNull, reason: path);
        expect(redirect(location: path), isNull, reason: 'đã đăng nhập vẫn mở được $path');
      }
      for (final path in ['/kanji', '/kanabc', '/study', '/home', '/vocabulary']) {
        expect(redirect(location: path, isAuthenticated: false), startsWith('/login?from='), reason: path);
      }
    });

    test('splash không đưa ra ngoài app hay quay lại chính nó', () {
      for (final from in ['//evil.example.com', 'https://evil.example.com', '/splash?from=%2Fhome']) {
        expect(redirect(location: '/splash', from: from), '/home', reason: from);
      }
    });

    test('khôi phục xong mà không có đích thì về trang chủ', () {
      expect(redirect(location: '/splash'), '/home');
    });

    test('chưa đăng nhập thì về login kèm đích ban đầu', () {
      expect(
        redirect(location: '/kanji', isAuthenticated: false),
        '/login?from=%2Fkanji',
      );
    });

    test('chưa đăng nhập vẫn vào được trang công khai', () {
      for (final path in AppRouter.publicPaths) {
        expect(
          redirect(location: path, isAuthenticated: false),
          isNull,
          reason: '$path phải mở được khi chưa đăng nhập',
        );
      }
    });

    test('đã đăng nhập thì không ở lại trang login', () {
      expect(redirect(location: '/login'), '/home');
    });

    test('đăng nhập xong thì router đưa về đúng trang định mở trước khi bị chặn', () {
      // Router tự chuyển trang ngay khi AuthProvider báo đã đăng nhập. Để màn
      // đăng nhập tự `go` theo sau thì hai bên chạy đua: màn đã bị gỡ khỏi cây
      // route và `GoRouterState.of` ném lỗi (gặp trên Android).
      expect(redirect(location: '/login', from: '/kanji/abc'), '/kanji/abc');
    });

    test('đích sau đăng nhập không được là trang công khai hay địa chỉ ngoài app', () {
      for (final from in ['/login', '/register', '//evil.example.com', 'https://evil.example.com', '']) {
        expect(redirect(location: '/login', from: from), '/home', reason: from);
      }
    });

    test('chính sách riêng tư và trang giới thiệu mở được dù đã đăng nhập hay chưa', () {
      for (final location in ['/privacy', '/about']) {
        expect(redirect(location: location, isAuthenticated: false), isNull, reason: location);
        expect(redirect(location: location), isNull, reason: location);
      }
      expect(AppRouter.contract.containsAll(AppRouter.openPaths), isTrue);
    });

    test('đã đăng nhập vẫn vào được link đặt lại mật khẩu trong email', () {
      // Link trong email có dạng `<base>/#/reset-password?token=...`. Người
      // đang đăng nhập bấm vào đó vẫn phải tới được màn đặt lại mật khẩu.
      expect(redirect(location: '/reset-password'), isNull);
    });

    test('không phải admin thì route quản trị trả trang cấm truy cập', () {
      expect(redirect(location: '/admin/users'), '/forbidden');
      expect(redirect(location: '/admin'), '/forbidden');
    });

    test('admin vào được route quản trị', () {
      expect(redirect(location: '/admin/users', isAdmin: true), isNull);
    });

    test('trang thường không bị chuyển hướng', () {
      expect(redirect(location: '/vocabulary'), isNull);
      expect(redirect(location: '/vocabulary/abc123'), isNull);
    });
  });
}
