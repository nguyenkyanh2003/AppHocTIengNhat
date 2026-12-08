import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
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
    final colors = context.colors;
    if (busy) {
      return const SizedBox(
        height: 64,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (unavailable) {
      return _Pair(
        left: CozyOutlineButton(label: 'Bỏ qua', height: 64, onPressed: onSkip),
        right: CozyOutlineButton(
          label: 'Xoá khỏi lịch ôn',
          height: 64,
          foreground: colors.readable(colors.bad),
          onPressed: onRemove,
        ),
      );
    }

    if (!revealed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tooltip(
            message: 'Phím cách',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onReveal,
                child: DashedBox(
                  radius: 16,
                  color: colors.border,
                  width: 1.5,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                        child: Text('Lật thẻ',
                            textAlign: TextAlign.center,
                            style: AppTypography.ui(size: 15, weight: FontWeight.w700, color: colors.textSecondary)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(child: CozyTextLink(label: 'Bỏ qua trong phiên này', onPressed: onSkip)),
        ],
      );
    }

    final forgotten = srsIntervalLabel(progress.daysIfForgotten);
    final remembered = srsIntervalLabel(progress.daysIfRemembered);

    return _Pair(
      left: Tooltip(
        message: 'Mũi trái · gặp lại $forgotten',
        child: _GradeButton(
          label: 'Chưa nhớ',
          when: forgotten,
          background: colors.surface,
          foreground: colors.textPrimary,
          muted: colors.textSecondary,
          border: colors.border,
          onPressed: () => onAnswer(false),
        ),
      ),
      right: Tooltip(
        message: 'Mũi phải · gặp lại $remembered',
        child: _GradeButton(
          label: 'Nhớ',
          when: remembered,
          background: colors.action,
          foreground: colors.onAction,
          muted: colors.onAction.withValues(alpha: 0.9),
          onPressed: () => onAnswer(true),
        ),
      ),
    );
  }
}

/// Nút chấm cao 64: tên nút đậm, bên dưới nhỏ hơn là khi nào gặp lại thẻ.
class _GradeButton extends StatelessWidget {
  const _GradeButton({
    required this.label,
    required this.when,
    required this.background,
    required this.foreground,
    required this.muted,
    required this.onPressed,
    this.border,
  });

  final String label;
  final String when;
  final Color background;
  final Color foreground;
  final Color muted;
  final Color? border;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: border == null ? BorderSide.none : BorderSide(color: border!, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: foreground)),
                  Text(when,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: muted)),
                ],
              ),
            ),
          ),
        ),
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
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: right),
        ],
      ),
    );
  }
}
