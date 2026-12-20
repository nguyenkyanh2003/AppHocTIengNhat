import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Lỗi của lần gửi gần nhất, đặt ngay trong biểu mẫu: nền đỏ nhạt, chữ mực
/// chính để đọc được. Biểu mẫu đã có hộp này thì không bắn thêm thông báo nổi:
/// hai chỗ báo cùng một lỗi làm người dùng tưởng có hai vấn đề khác nhau.
class FormErrorBox extends StatelessWidget {
  const FormErrorBox({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.10),
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.error.withValues(alpha: 0.6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colors.readable(colors.error), size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTypography.ui(
                    size: AppTypography.body, weight: FontWeight.w600, color: colors.textPrimary, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
