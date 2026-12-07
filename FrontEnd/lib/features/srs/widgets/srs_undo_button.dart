import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

/// Lấy lại lượt vừa chấm khi bấm nhầm "Nhớ"/"Chưa nhớ". Chỉ hiện trong lúc
/// lượt đó còn chờ gửi (xem `SrsProvider.undoWindow`); gửi xong thì tự biến mất.
class SrsUndoButton extends StatelessWidget {
  const SrsUndoButton({super.key, required this.remembered, required this.onUndo});

  final bool remembered;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Tooltip(
        message: 'Ctrl + Z',
        child: TextButton.icon(
          onPressed: onUndo,
          style: TextButton.styleFrom(foregroundColor: context.colors.textSecondary),
          icon: const Icon(Icons.undo_rounded),
          label: Text('Hoàn tác "${remembered ? 'Nhớ' : 'Chưa nhớ'}"'),
        ),
      ),
    );
  }
}
