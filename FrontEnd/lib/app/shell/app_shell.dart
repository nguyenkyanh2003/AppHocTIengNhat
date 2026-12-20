import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/srs/providers/srs_provider.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../shared/widgets/cozy_controls.dart';
import '../../shared/widgets/line_icon.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_navigation.dart';

/// Khung điều hướng chính, đổi hình dạng theo bề rộng **cửa sổ**.
///
/// | Bề rộng cửa sổ | Hình dạng |
/// | --- | --- |
/// | `< AppBreakpoints.rail` | `NavigationBar` ở dưới |
/// | `>= AppBreakpoints.rail` | `NavigationRail` thu gọn |
/// | `>= AppBreakpoints.railExtended` | `NavigationRail` mở rộng, có nhãn |
///
/// ## Vì sao dùng `MediaQuery` ở đây mà `ContentPane` lại dùng `LayoutBuilder`
///
/// Hai câu hỏi khác nhau. "Cửa sổ này nên có rail hay thanh dưới?" là câu hỏi
/// về **cửa sổ** — `MediaQuery.sizeOf` trả lời đúng. "Vùng nội dung còn lại
/// rộng bao nhiêu sau khi rail đã chiếm chỗ?" là câu hỏi về **ràng buộc bố
/// cục** — chỉ `LayoutBuilder` biết, vì bề rộng cửa sổ không trừ đi rail.
/// Dùng `MediaQuery` cho câu hỏi thứ hai sẽ tính thừa đúng bằng bề rộng rail.
///
/// ## Trách nhiệm
///
/// Shell **không** dựng `AppBar`, không bọc `SafeArea` quanh trang và không
/// giới hạn bề rộng nội dung. Trang do `AppScaffold` dựng, bề rộng do
/// `ContentPane` quyết.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  void _onSelect(BuildContext context, AppDestination destination) {
    // `go` chứ không `push`: đây là chuyển nhánh điều hướng chính, không phải
    // mở thêm một trang chồng lên. `push` sẽ chất đống lịch sử mỗi lần bấm
    // qua lại giữa các đích đến.
    context.go(destination.path);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);
    final destinations = AppNavigation.visibleDestinations(
      context,
      isAdmin: isAdmin,
    );
    final location = GoRouterState.of(context).uri.path;
    final index = AppNavigation.indexOfLocation(destinations, location);
    final home = destinations.first.path;

    // Phím Back của Android ở trang gốc của một tab: về Trang chủ trước, chỉ từ
    // Trang chủ mới thoát app. Trang mở chồng trong tab đã tự lùi trước khi tới đây.
    return PopScope(
      canPop: location == home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(home);
      },
      child: _layout(context, destinations, location, index),
    );
  }

  Widget _layout(BuildContext context, List<AppDestination> destinations, String location, int index) {
    // Trang có trình báo tin riêng: thông báo nổi nằm trong trang nên nút "+"
    // của trang tự nhích lên. Dùng chung trình của cả app thì thông báo vẽ ở
    // khung ngoài và che mất nút đó bốn giây sau mỗi lần lưu.
    final page = ScaffoldMessenger(child: child);

    final width = MediaQuery.sizeOf(context).width;
    if (width < AppBreakpoints.rail) {
      // NavigationBar giới hạn chữ ở 1,3 lần nhưng không tự tăng chiều cao.
      // Khi nhãn cần hai dòng, chia đồng đều để các biểu tượng vẫn thẳng hàng.
      final caption = MediaQuery.textScalerOf(context).scale(AppTypography.caption);
      final scale = (caption / AppTypography.caption).clamp(1.0, 1.3);
      final twoLines = width / destinations.length < 64 * scale;
      return Scaffold(
        body: page,
        // Viền trên 1px tách thanh dưới khỏi nội dung, thay cho bóng đổ.
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.border)),
          ),
          child: NavigationBar(
            height: twoLines ? 96 : null,
            selectedIndex: index < 0 ? 0 : index,
            onDestinationSelected: (i) => _onSelect(context, destinations[i]),
            // Quá 5 đích đến thì nhãn luôn hiện sẽ bị cắt trên máy 360px; chỉ
            // hiện nhãn của mục đang chọn giữ được chữ đọc được.
            labelBehavior: destinations.length > 5
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final d in destinations)
                DefaultTextStyle.merge(
                  textAlign: TextAlign.center,
                  child: NavigationDestination(
                    icon: _NavIcon(destination: d, selected: false),
                    selectedIcon: _NavIcon(destination: d, selected: true),
                    label: twoLines ? d.label.replaceFirst(' ', '\n') : d.label,
                    tooltip: d.label,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final extended = width >= AppBreakpoints.railExtended;
    return Scaffold(
      body: Row(
        children: [
          // Nền rail phủ cả phần tai thỏ và thanh trạng thái khi điện thoại nằm ngang.
          ColoredBox(
            color: NavigationRailTheme.of(context).backgroundColor ?? context.colors.surface,
            child: SafeArea(
              right: false,
              child: _AdaptiveRail(
                destinations: destinations,
                selectedIndex: index,
                extended: extended,
                onSelect: (i) => _onSelect(context, destinations[i]),
                // Đang ở trang tìm kiếm rồi thì không chồng thêm một trang nữa.
                onSearch: () {
                  if (location != '/search') context.push('/search');
                },
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          // Mỗi trang trong `Navigator` có một lớp chặn giấu khỏi trình đọc màn
          // hình mọi thứ vẽ **trước** nó trong cùng khối ngữ nghĩa — ở đây là cả
          // rail. Tách trang thành khối riêng để lớp chặn chỉ có tác dụng bên trong.
          Expanded(
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              // Rail đã né tai thỏ bên trái; để nguyên thì trang lùi vào thêm lần nữa.
              child: MediaQuery.removePadding(context: context, removeLeft: true, child: page),
            ),
          ),
        ],
      ),
    );
  }
}

/// `NavigationRail` cuộn được khi cửa sổ thấp.
///
/// `NavigationRail` tự nó không cuộn: với 6 đích đến trên một cửa sổ thấp
/// (hoặc khi người dùng phóng to cỡ chữ hệ thống) nó tràn và báo lỗi bố cục.
/// `IntrinsicHeight` + `ConstrainedBox(minHeight: viewport)` là cách dựng
/// chuẩn để rail giãn hết chiều cao khi còn chỗ và cuộn khi hết chỗ.
class _AdaptiveRail extends StatelessWidget {
  const _AdaptiveRail({
    required this.destinations,
    required this.selectedIndex,
    required this.extended,
    required this.onSelect,
    required this.onSearch,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onSelect;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = NavigationRailTheme.of(context);
    // Rail mở rộng có chỗ cho chữ cỡ đọc; cỡ nhãn nhỏ chỉ hợp với rail thu gọn,
    // nơi nhãn nằm dưới biểu tượng.
    TextStyle? label(TextStyle? style) => extended ? style?.copyWith(fontSize: AppTypography.body) : style;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              extended: extended,
              minExtendedWidth: AppBreakpoints.railExtendedWidth,
              // `selectedIndex: null` khi trang hiện tại không thuộc đích đến
              // nào, để rail không tô sáng nhầm mục.
              selectedIndex: selectedIndex < 0 ? null : selectedIndex,
              onDestinationSelected: onSelect,
              leading: _RailHeader(extended: extended, onSearch: onSearch),
              selectedLabelTextStyle: label(theme.selectedLabelTextStyle),
              unselectedLabelTextStyle: label(theme.unselectedLabelTextStyle),
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: _NavIcon(destination: d, selected: false),
                    selectedIcon: _NavIcon(destination: d, selected: true),
                    label: Text(d.label),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Đầu rail: biểu tượng, tên app và lối tìm kiếm — có ở mọi trang, thay vì phải
/// vào Học tập rồi cuộn tới ô Tìm kiếm.
class _RailHeader extends StatelessWidget {
  const _RailHeader({required this.extended, required this.onSearch});

  final bool extended;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!extended) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandMark(size: 40),
          const SizedBox(height: AppSpacing.sm),
          CozyIconButton(
            icon: CozyIcon.search,
            tooltip: 'Tìm kiếm',
            onPressed: onSearch,
            color: colors.textSecondary,
          ),
        ],
      );
    }
    return SizedBox(
      width: AppBreakpoints.railExtendedWidth,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLockup(markSize: 40, tagline: false),
            const SizedBox(height: AppSpacing.lg),
            _SearchField(onTap: onSearch),
          ],
        ),
      ),
    );
  }
}

/// Trông như ô nhập nhưng là một nút: gõ và xem kết quả ở trang Tìm kiếm.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Tìm kiếm',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  LineIcon(CozyIcon.search, size: 18, color: colors.textSecondary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Tìm từ, kanji, ngữ pháp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                          size: AppTypography.bodySmall, weight: FontWeight.w600, color: colors.textSecondary),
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

/// Icon nét mảnh của bản thiết kế cho các đích đến chính; đích đến khác (quản
/// trị) giữ icon Material. Ôn tập mang số thẻ đến hạn.
class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.destination, required this.selected});

  final AppDestination destination;
  final bool selected;

  static final Map<String, LineIconData> _icons = {
    '/home': CozyIcon.home,
    '/study': CozyIcon.book,
    '/review': CozyIcon.cards,
    '/progress': CozyIcon.bars,
    '/account': CozyIcon.person,
  };

  @override
  Widget build(BuildContext context) {
    final line = _icons[destination.path];
    final icon = line == null
        ? Icon(selected ? destination.selectedIcon : destination.icon)
        : LineIcon(line, strokeWidth: selected ? 2 : 1.8);
    if (destination.path != '/review') return icon;
    final due = _dueCount(context);
    if (due == 0) return icon;
    return Badge(
      // Không cho xuống dòng: bề rộng huy hiệu làm tròn hụt một chút là "38"
      // gãy thành "3" và "8" nằm khuất bên dưới.
      label: Text(due > 99 ? '99+' : '$due', softWrap: false, maxLines: 1),
      backgroundColor: context.colors.clay,
      textColor: AppColors.ink,
      textStyle: AppTypography.ui(size: 11, weight: FontWeight.w800),
      offset: const Offset(10, -6),
      child: icon,
    );
  }

  /// Màn thử không lắp `SrsProvider` thì coi như không có thẻ đến hạn.
  static int _dueCount(BuildContext context) {
    try {
      return context.select<SrsProvider, int>((srs) => srs.dueCount ?? 0);
    } on ProviderNotFoundException {
      return 0;
    }
  }
}
