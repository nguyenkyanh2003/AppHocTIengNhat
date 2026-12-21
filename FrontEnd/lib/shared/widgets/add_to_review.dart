import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/state/view_state.dart';
import 'cozy_controls.dart';
import 'line_icon.dart';

/// Nút đưa những gì vừa làm sai vào lịch ôn, dùng ở cuối Đoán nghĩa qua Hán Việt, chặng ôn
/// và kết quả bài tập. Thêm xong thì thay bằng một dòng nói khi nào gặp lại.
class AddToReview extends StatelessWidget {
  const AddToReview({super.key, required this.label, required this.noun, required this.state, required this.onAdd});

  final String label;

  /// Thứ được thêm, để đọc trong câu báo xong: "từ", "câu".
  final String noun;

  /// Số thẻ **mới** thêm; `0` là mọi thứ đã nằm sẵn trong lịch.
  final ViewState<int> state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (state.valueOrNull case final added?) {
      return Semantics(
        liveRegion: true,
        child: Row(
          children: [
            LineIcon(CozyIcon.check, size: 20, strokeWidth: 2.6, color: colors.readable(colors.ok)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                  added == 0
                      ? 'Các $noun này đã có trong lịch ôn.'
                      : 'Đã thêm $added $noun vào lịch ôn. Gặp lại từ ngày mai.',
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall,
                      weight: FontWeight.w700,
                      color: colors.textPrimary,
                      height: 1.4)),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CozyOutlineButton(
          label: state.isLoading ? 'Đang thêm…' : label,
          leadingIcon: CozyIcon.plus,
          height: 48,
          onPressed: state.isLoading ? null : onAdd,
        ),
        if (state.errorOrNull case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(error,
              style: AppTypography.ui(
                  size: AppTypography.bodySmall, color: colors.readable(colors.error), height: 1.4)),
        ],
      ],
    );
  }
}
