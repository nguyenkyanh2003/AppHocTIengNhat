import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/srs_progress.dart';

/// "ngày mai" / "sau 7 ngày": khi nào gặp lại thẻ, đọc như câu nói thường.
String srsIntervalLabel(int days) => days == 1 ? 'ngày mai' : 'sau $days ngày';

/// Nút thao tác dưới thẻ ôn, theo đúng thứ tự của một lượt: lật thẻ trước,
/// rồi mới tự đánh giá "Nhớ" / "Chưa nhớ".
///
/// Sau khi lật, mỗi nút chấm in sẵn khi nào gặp lại thẻ nếu bấm nó (như Anki):
/// người học thấy hệ quả trước khi chọn, thay vì bấm "Chưa nhớ" mà không biết
/// thẻ quay về hộp 1.
///
/// Thẻ mất nội dung không trả lời được — chỉ còn bỏ qua hoặc xoá. Mọi nút tắt
/// khi đang gửi, để bấm đôi không thành hai lượt.
class SrsAnswerBar extends StatelessWidget {
  const SrsAnswerBar({
    super.key,
    required this.progress,
    required this.revealed,
    required this.unavailable,
    required this.busy,
    required this.onReveal,
    required this.onAnswer,
    required this.onSkip,
    required this.onRemove,
  });

  /// Tiến độ của thẻ đang mở — để báo trước lịch của từng nút chấm.
  final SrsProgress progress;
  final bool revealed;
  final bool unavailable;
  final bool busy;
  final VoidCallback onReveal;
  final ValueChanged<bool> onAnswer;
  final VoidCallback onSkip;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (unavailable) {
      return _Pair(
        left: OutlinedButton.icon(
          onPressed: onSkip,
          icon: const Icon(Icons.skip_next),
          label: const Text('Bỏ qua'),
        ),
        right: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorStrong,
              foregroundColor: Colors.white),
          onPressed: onRemove,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Xoá khỏi lịch ôn'),
        ),
      );
    }

    if (!revealed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tooltip(
            message: 'Phím cách',
            child: FilledButton.icon(
              onPressed: onReveal,
              icon: const Icon(Icons.flip),
              label: const Text('Lật thẻ'),
            ),
          ),
          AppGap.sm,
          TextButton(
              onPressed: onSkip, child: const Text('Bỏ qua trong phiên này')),
        ],
      );
    }

    final forgotten = srsIntervalLabel(progress.daysIfForgotten);
    final remembered = srsIntervalLabel(progress.daysIfRemembered);

    return _Pair(
      left: Tooltip(
        message: 'Mũi trái · gặp lại $forgotten',
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: context.colors.error),
          onPressed: () => onAnswer(false),
          icon: const Icon(Icons.close),
          label: _GradeLabel(label: 'Chưa nhớ', when: forgotten),
        ),
      ),
      right: Tooltip(
        message: 'Mũi phải · gặp lại $remembered',
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.successStrong,
              foregroundColor: Colors.white),
          onPressed: () => onAnswer(true),
          icon: const Icon(Icons.check),
          label: _GradeLabel(label: 'Nhớ', when: remembered),
        ),
      ),
    );
  }
}

/// Tên nút và, nhỏ hơn bên dưới, khi nào gặp lại thẻ. Màu chữ thừa hưởng từ
/// nút nên đọc được trên cả nền viền lẫn nền đặc.
class _GradeLabel extends StatelessWidget {
  const _GradeLabel({required this.label, required this.when});

  final String label;
  final String when;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, textAlign: TextAlign.center),
          Text(
            when,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: DefaultTextStyle.of(context).style.color),
          ),
        ],
      ),
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: left),
        AppGap.md,
        Expanded(child: right),
      ],
    );
  }
}
