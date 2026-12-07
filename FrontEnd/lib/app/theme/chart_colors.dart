import 'package:flutter/material.dart';

/// Màu chuỗi số liệu cho biểu đồ có hai đường trở lên.
///
/// Bảng sage/kem của app dịu tới mức xanh sage và đất nung lẫn vào nhau với
/// người mù màu đỏ–lục, nên biểu đồ nhiều chuỗi dùng cặp xanh lam – vàng đất:
/// vẫn ấm, mà tách được với cả người nhìn màu kém. Hai cặp đã chạy qua bộ kiểm
/// tra bảng màu (độ sáng, độ bão hoà, tách màu khi mù màu, tương phản với nền
/// thẻ) ở đúng nền thẻ của từng chế độ. Chế độ tối có cặp riêng, không phải
/// đảo màu tự động.
///
/// Thứ tự cố định: chuỗi thứ nhất luôn là [first]. Chữ (nhãn, giá trị) không
/// bao giờ tô bằng các màu này — chúng chỉ dành cho nét và cột.
class ChartColors {
  const ChartColors._({required this.first, required this.second});

  final Color first;
  final Color second;

  static const light = ChartColors._(first: Color(0xFF2F6FA0), second: Color(0xFFB8692A));
  static const dark = ChartColors._(first: Color(0xFF5C99CF), second: Color(0xFFC98637));

  static ChartColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
