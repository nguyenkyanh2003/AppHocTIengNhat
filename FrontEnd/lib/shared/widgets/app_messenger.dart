import 'package:flutter/material.dart';

/// Trình báo tin của **cả app**, dùng cho thông báo hiện ngay trước khi rời
/// khung điều hướng (đổi mật khẩu, xoá tài khoản → màn đăng nhập).
///
/// Trang trong khung có `ScaffoldMessenger` riêng (xem `AppShell`), mất cùng
/// khung khi ra màn đăng nhập; thông báo đưa vào đó sẽ không ai kịp đọc.
ScaffoldMessengerState appMessengerOf(BuildContext context) =>
    ScaffoldMessenger.of(Navigator.of(context, rootNavigator: true).context);
