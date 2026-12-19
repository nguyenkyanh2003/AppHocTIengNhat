import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/auth/providers/auth_provider.dart';
import '../features/notifications/widgets/achievement_toast_host.dart';
import './app_brand.dart';
import './app_providers.dart';
import './localization/app_localizations.dart';
import '../shared/widgets/up_navigation.dart';
import './router/app_router.dart';
import './router/parent_route.dart';
import './shell/app_navigation.dart';
import './theme/app_scroll_behavior.dart';
import './theme/app_theme.dart';
import './theme/theme_provider.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialThemeMode = ThemeMode.system});

  /// Lựa chọn giao diện đã lưu, đọc trước `runApp` (xem [ThemeProvider.loadSaved]).
  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: createAppProviders(initialThemeMode: initialThemeMode),
      child: const _AppView(),
    );
  }
}

/// Dựng `GoRouter` **một lần** rồi giữ nguyên suốt vòng đời ứng dụng.
///
/// Router phải ổn định: dựng lại nó ở mỗi lần `build` sẽ xoá sạch lịch sử
/// điều hướng và trạng thái của từng nhánh mỗi khi `AuthProvider` phát tín
/// hiệu — tức là mỗi lần cập nhật hồ sơ hay đổi mật khẩu. Thay đổi đăng nhập
/// và quyền được truyền vào qua `refreshListenable`, chỉ khiến router **tính
/// lại redirect** chứ không dựng lại cây điều hướng.
class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.create(context.read<AuthProvider>());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  /// Hàm tĩnh: giữ nguyên qua các lần build để `UpNavigation` không báo đổi.
  static String? _parentOf(BuildContext context, String location) => parentRouteOf(
        location,
        routes: AppRouter.contract,
        destinations: AppNavigation.destinations(context),
      );

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<ThemeProvider, ThemeMode>((theme) => theme.mode);

    return MaterialApp.router(
      title: appName,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      // Chỉ có tiếng Việt: khoảng 1.200 chuỗi viết thẳng trong code, nên lựa
      // chọn English/日本語 cũ chỉ đổi được vài màn và đã bị bỏ.
      locale: const Locale('vi', 'VN'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN')],
      routerConfig: _router,
      // Báo huy hiệu vừa nhận ở mọi màn, kể cả màn học toàn màn hình.
      builder: (context, child) => UpNavigation(
        parentOf: _parentOf,
        child: AchievementToastHost(
          onOpenAchievements: () => _router.push('/achievements'),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
