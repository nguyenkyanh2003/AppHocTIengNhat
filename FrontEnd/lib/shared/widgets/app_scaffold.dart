import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../app/theme/app_tokens.dart';
import 'up_navigation.dart';

/// Khung trang chuẩn: `AppBar`, thao tác, tab, `SafeArea` và nút nổi.
///
/// ## Ranh giới trách nhiệm
///
/// `AppScaffold` sở hữu **khung trang**. Nó cố ý **không** sở hữu:
///
/// - **Vùng cuộn.** Mỗi vùng nội dung tự quyết cách cuộn của mình. Một wrapper
///   cuộn dùng chung sẽ làm vỡ `TabBarView`, `PageView` và mọi `Expanded`
///   chứa danh sách — chúng cần chiều cao có giới hạn.
/// - **Bề rộng nội dung.** Việc đó của `ContentPane`.
/// - **Thanh điều hướng chính.** Việc đó của `AppShell`.
///
/// ## Làm mới dữ liệu
///
/// [onRefresh] dựng một **nút** trên `AppBar` khi màn rộng từ
/// [AppBreakpoints.rail] — dùng được bằng chuột và bàn phím, là đường làm mới
/// duy nhất trên desktop. Trên điện thoại nút bị ẩn: kéo xuống để làm mới là
/// thói quen sẵn có, thêm nút chỉ chiếm chỗ trên thanh trên. Vì vậy màn nào
/// truyền [onRefresh] cũng phải tự gắn `RefreshIndicator` vào **đúng danh
/// sách** cần làm mới, không bọc cả trang.
///
/// ## Nút quay lên
///
/// Trang mở thẳng bằng link, thông báo hay F5 trên web không có gì để pop, nên
/// `AppBar` không tự dựng nút Back. Khi đó khung trang dựng nút quay lên dẫn về
/// trang cha ([UpNavigation]), để người học không bị kẹt ở một trang lẻ.
///
/// ## SafeArea
///
/// Inset được áp **một lần duy nhất** ở đây. `AppShell` không bọc `SafeArea`
/// quanh trang, và screen cũng không tự bọc thêm.
class AppScaffold extends StatefulWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.onRefresh,
    this.refreshTooltip = 'Làm mới',
    this.bottom,
    this.floatingActionButton,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.backgroundColor,
    this.appBar,
    this.chromeless = false,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  /// Có giá trị thì thêm nút làm mới vào cuối [actions] (chỉ ở màn rộng).
  final Future<void> Function()? onRefresh;
  final String refreshTooltip;

  /// `TabBar` hoặc thanh phụ nằm dưới tiêu đề.
  final PreferredSizeWidget? bottom;

  final Widget? floatingActionButton;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Color? backgroundColor;

  /// Thanh trên cùng tự dựng, thay cho `AppBar` chuẩn (Trang chủ có logo, chấm
  /// thông báo). Có giá trị thì [title], [actions], [onRefresh], [leading],
  /// [bottom] không được dùng.
  final PreferredSizeWidget? appBar;

  /// Không có thanh trên cùng: màn tự dựng đầu trang trong [body] (các màn
  /// theo bản thiết kế Japanese Cozy — đầu trang liền với nền giấy). [title]
  /// khi đó chỉ còn là nhãn cho trình đọc màn hình.
  final bool chromeless;

  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await widget.onRefresh!();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  /// Nút quay lên khi không có trang nào để pop; `null` để `AppBar` tự lo.
  Widget? _upButton(BuildContext context) {
    if (!widget.automaticallyImplyLeading) return null;
    if (ModalRoute.of(context)?.impliesAppBarDismissal ?? false) return null;
    final parent = UpNavigation.parentOfCurrent(context);
    if (parent == null) return null;
    return BackButton(onPressed: () => context.go(parent));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.rail;
    final actions = <Widget>[
      ...?widget.actions,
      if (widget.onRefresh != null && wide)
        IconButton(
          onPressed: _refreshing ? null : _refresh,
          tooltip: widget.refreshTooltip,
          icon: const Icon(Icons.refresh),
        ),
    ];

    if (widget.chromeless) {
      return Scaffold(
        backgroundColor: widget.backgroundColor,
        body: Semantics(
          label: widget.title,
          container: true,
          explicitChildNodes: true,
          child: SafeArea(child: widget.body),
        ),
        floatingActionButton: widget.floatingActionButton,
      );
    }

    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: widget.appBar ?? AppBar(
        title: Text(widget.title),
        leading: widget.leading ?? _upButton(context),
        automaticallyImplyLeading: widget.automaticallyImplyLeading,
        actions: actions.isEmpty ? null : actions,
        bottom: widget.bottom,
      ),
      // `top: false` vì `AppBar` đã tiêu thụ inset trên; để `bottom` mặc định
      // để trang vẫn tránh gesture bar khi `AppShell` không dựng thanh dưới.
      body: SafeArea(top: false, child: widget.body),
      floatingActionButton: widget.floatingActionButton,
    );
  }
}
