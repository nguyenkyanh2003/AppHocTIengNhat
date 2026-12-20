import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';

/// Kiểm cả biểu mẫu, trả `true` khi hợp lệ. Có ô sai thì cuộn tới ô sai đầu
/// tiên: nút gửi nằm cuối biểu mẫu, nên trên điện thoại lỗi của ô đầu ở ngoài
/// màn hình và người dùng chỉ thấy bấm nút mà không có gì xảy ra.
bool validateForm(GlobalKey<FormState> form) {
  final invalid = form.currentState!.validateGranularly();
  if (invalid.isEmpty) return true;
  Scrollable.ensureVisible(
    invalid.first.context,
    alignment: 0.15,
    duration: AppDurations.normal,
    curve: Curves.easeOut,
  );
  return false;
}
