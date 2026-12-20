import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import './router/open_popups.dart';
import './router/parent_route.dart';
import './shell/app_navigation.dart';
import './theme/app_scroll_behavior.dart';
import './theme/app_theme.dart';
import './theme/snack_bar_sizing.dart';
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

class _AppViewState extends State<_AppView> with WidgetsBindingObserver {
  late final GoRouter _router;
  final _popups = OpenPopups();

  @override
  void initState() {
    super.initState();
    _router = AppRouter.create(context.read<AuthProvider>(), popups: _popups);
    // Đăng ký trước `Router` (được dựng ở `build`) nên được báo trước nó.
    WidgetsBinding.instance.addObserver(this);
  }

  /// Trình duyệt đổi địa chỉ (Back, Forward, gõ URL): dọn hộp thoại của trang
  /// cũ, rồi để `GoRouter` xử lý địa chỉ mới như thường.
  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    _popups.closeAll();
    return false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsFor(Theme.of(context).brightness),
        child: SnackBarSizing(
          child: UpNavigation(
            parentOf: _parentOf,
            child: AchievementToastHost(
              onOpenAchievements: () => _router.push('/achievements'),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Giờ, pin, sóng của máy phải đọc được trên nền app: chữ tối ở giao diện sáng
/// và ngược lại. `AppBar` tự đặt cho màn của nó; màn không có `AppBar` (đăng
/// nhập, Trang chủ) thì không ai đặt, nên máy giữ màu của lần trước.
SystemUiOverlayStyle systemBarsFor(Brightness brightness) {
  final icons = brightness == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    // iOS hiểu ngược lại: đây là độ sáng của nền phía sau chữ.
    statusBarBrightness: brightness,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
  );
}
