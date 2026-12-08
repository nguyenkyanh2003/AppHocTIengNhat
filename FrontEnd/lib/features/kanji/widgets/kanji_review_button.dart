import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../srs/models/srs_progress.dart';

/// Thanh dưới trang chi tiết Kanji: "Tập viết" và nút đưa chữ vào lịch ôn.
///
/// Chữ đã có thẻ thì nút thành "Đã thêm vào ôn tập" (bấm lại để gỡ) và phía
/// trên hiện hộp đang đứng cùng lần ôn tới.
class KanjiDetailActions extends StatelessWidget {
  const KanjiDetailActions({
    super.key,
    required this.progress,
    required this.saving,
    required this.onToggleReview,
    required this.onWrite,
  });

  /// Thẻ ôn của người đang xem; `null` khi chữ chưa có trong lịch ôn.
  final SrsProgress? progress;
  final bool saving;
  final VoidCallback onToggleReview;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = progress;
    // Khe dưới của Scaffold cho chiều cao tự do; ContentPane căn giữa nên sẽ
    // giãn hết cỡ nếu không bó lại bằng một Column co.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: SafeArea(
            top: false,
            child: ContentPane(
              maxWidth: AppContentWidth.reading,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (current != null) ...[
                    Text(
                      'Hộp ${current.box}/${SrsProgress.maxBox} · lần ôn tới ${_formatDate(current.nextReview)}',
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        flex: 10,
                        child: CozyOutlineButton(label: 'Tập viết', leadingIcon: CozyIcon.pencil, onPressed: onWrite),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 14,
                        child: current == null
                            ? CozyPrimaryButton(
                                label: 'Thêm vào ôn tập',
                                leadingIcon: CozyIcon.plus,
                                height: 52,
                                fontSize: 15,
                                busy: saving,
                                onPressed: onToggleReview,
                              )
                            : CozyOutlineButton(
                                label: 'Đã thêm vào ôn tập',
                                leadingIcon: CozyIcon.check,
                                foreground: colors.primaryStrong,
                                onPressed: saving ? null : onToggleReview,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _formatDate(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
  }
}
