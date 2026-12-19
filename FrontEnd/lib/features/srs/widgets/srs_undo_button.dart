import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/line_icon.dart';

/// Lấy lại lượt vừa chấm khi bấm nhầm "Nhớ"/"Chưa nhớ". Chỉ hiện trong lúc
/// lượt đó còn chờ gửi (xem `SrsProvider.undoWindow`); gửi xong thì tự biến mất.
///
/// Một dải giấy mảnh trên hàng nút chấm, không phải thông báo nổi: bấm nhầm là
/// chuyện thường, chỗ sửa nằm ngay cạnh chỗ bấm.
class SrsUndoButton extends StatelessWidget {
  const SrsUndoButton({super.key, required this.remembered, required this.onUndo});

  final bool remembered;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text('Bấm nhầm?',
                style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: Tooltip(
                message: 'Ctrl + Z',
                child: TextButton.icon(
                  onPressed: onUndo,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primary,
                    minimumSize: const Size(0, 40),
                    textStyle: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800),
                  ),
                  icon: LineIcon(CozyIcon.undo, size: 18, color: colors.primary),
                  label: Text('Hoàn tác "${remembered ? 'Nhớ' : 'Chưa nhớ'}"', textAlign: TextAlign.end),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
