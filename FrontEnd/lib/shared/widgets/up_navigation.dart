import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Cách tìm trang cha của trang đang mở, cho nút quay lên của [AppScaffold].
///
/// Mở một trang bằng link, bằng thông báo hay bấm F5 trên web thì trang đó là
/// trang duy nhất trong ngăn xếp: không có gì để pop, `AppBar` không dựng nút
/// Back và người học bị kẹt. Khi đó [AppScaffold] hỏi widget này trang cha để
/// dựng một nút quay lên dẫn về đó.
///
/// Cây route nằm ở `app/`, nên cách tìm được truyền xuống từ đó thay vì để
/// `shared/` import router.
class UpNavigation extends InheritedWidget {
  const UpNavigation({super.key, required this.parentOf, required super.child});

  /// Trang cha của một địa chỉ, hoặc `null` nếu trang đó là gốc (một tab).
  final String? Function(BuildContext context, String location) parentOf;

  /// Trang cha của trang đang mở; `null` khi không có router (test dựng màn
  /// rời) hoặc trang là gốc.
  static String? parentOfCurrent(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<UpNavigation>();
    if (scope == null || GoRouter.maybeOf(context) == null) return null;
    // Bấm tab khác từ trang chi tiết: trang đang rời đi còn được dựng lại một nhịp,
    // lúc router đã bỏ nó khỏi sổ. `GoRouterState.of` khi đó lặp vô hạn, treo cả app.
    if (!(ModalRoute.of(context)?.isActive ?? true)) return null;
    final String location;
    try {
      location = GoRouterState.of(context).uri.path;
    } on GoError {
      // Trang mở bằng `Navigator.push` thường, không qua router: không có địa chỉ.
      return null;
    }
    return scope.parentOf(context, location);
  }

  @override
  bool updateShouldNotify(UpNavigation oldWidget) => parentOf != oldWidget.parentOf;
}
