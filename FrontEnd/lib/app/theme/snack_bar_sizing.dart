import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Gói thông báo nổi thành một khối giữa trang trên màn rộng.
///
/// Mặc định nó kéo dài hết bề ngang, nên trên máy tính câu báo nằm lọt ở góc
/// trái dưới của một dải trống, rất dễ bỏ qua. Theme không biết bề rộng màn nên
/// phần này phải đọc lúc chạy. Điện thoại giữ dải hết bề ngang.
class SnackBarSizing extends StatelessWidget {
  const SnackBarSizing({super.key, required this.child});

  final Widget child;

  static const double width = 480;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.rail;
    // Luôn bọc `Theme` để đổi cỡ cửa sổ qua mốc không dựng lại cả cây bên dưới.
    return Theme(
      data: wide ? theme.copyWith(snackBarTheme: theme.snackBarTheme.copyWith(width: width)) : theme,
      child: child,
    );
  }
}
