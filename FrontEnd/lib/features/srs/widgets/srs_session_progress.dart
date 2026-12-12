import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Vị trí trong phiên ôn: thẻ thứ mấy trên tổng số thẻ của **cả phiên**, không
/// phải của đợt 20 thẻ server vừa trả. Thanh mảnh nhích lên sau mỗi thẻ nên
/// phiên ôn có nhịp.
class SrsSessionProgress extends StatelessWidget {
  const SrsSessionProgress({
    super.key,
    required this.handled,
    required this.total,
  });

  /// Số thẻ đã xử lý trong phiên (nhớ, chưa nhớ, bỏ qua, xoá).
  final int handled;

  /// Số thẻ của cả phiên, xem `SrsProvider.sessionTotal`.
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final position = total == 0 ? 0 : (handled + 1).clamp(1, total);
    final ratio = total == 0 ? 0.0 : (handled / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Thẻ $position trên $total của phiên này',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Thẻ $position / $total',
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
              const SizedBox(height: AppSpacing.sm),
              SoftProgressBar(value: ratio, fill: AppColors.progress, height: 6),
            ],
          ),
        ),
      ],
    );
  }
}
