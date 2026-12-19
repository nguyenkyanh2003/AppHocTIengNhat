import 'package:flutter/widgets.dart';

/// Hộp thoại, tấm trượt và menu đang mở trong ứng dụng.
///
/// Các lớp nổi này không có địa chỉ riêng nên `GoRouter` không biết tới chúng:
/// trên web, bấm Back của trình duyệt (hay vuốt cạnh trên iPhone) thì trang bên
/// dưới đổi, còn hộp thoại của trang cũ vẫn che kín màn. [closeAll] được gọi
/// đúng lúc trình duyệt đổi địa chỉ để dọn chúng đi.
class OpenPopups {
  final _open = <PopupRoute<dynamic>>[];

  /// Mỗi `Navigator` cần một observer của riêng nó.
  NavigatorObserver observer() => _PopupObserver(_open);

  /// Đóng như khi bấm Huỷ. Lớp nằm dưới một trang khác (mở trang chi tiết từ
  /// tấm tra từ) được giữ lại, vì quay về vẫn còn cần tới.
  void closeAll() {
    for (final route in _open.reversed.toList()) {
      if (route.isCurrent) route.navigator?.pop();
    }
  }
}

class _PopupObserver extends NavigatorObserver {
  _PopupObserver(this._open);

  final List<PopupRoute<dynamic>> _open;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) _open.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _open.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _open.remove(route);
}
