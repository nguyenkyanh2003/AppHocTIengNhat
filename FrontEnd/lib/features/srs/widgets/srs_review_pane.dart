import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../models/srs_card.dart';
import 'srs_answer_bar.dart';
import 'srs_flashcard.dart';
import 'srs_grade_flash.dart';
import 'srs_session_progress.dart';

/// Một lượt ôn: vị trí trong phiên, thẻ, và hàng nút chấm.
///
/// Hàng nút **ghim ở đáy**, ngoài vùng cuộn. Mặt sau một thẻ từ vựng có từ,
/// cách đọc, Hán-Việt, nghĩa và một câu ví dụ — để hàng nút trong vùng cuộn
/// thì trên điện thoại hai nút quan trọng nhất của phiên tụt khỏi tầm thấy và
/// khỏi tầm ngón cái. Thanh dưới của màn bài tập cũng ghim, nên hai màn cùng
/// việc giờ hành xử giống nhau.
class SrsReviewPane extends StatelessWidget {
  const SrsReviewPane({
    super.key,
    required this.card,
    required this.queued,
    required this.handled,
    required this.due,
    required this.revealed,
    required this.busy,
    required this.actionError,
    required this.gradeToken,
    required this.lastRemembered,
    required this.onReveal,
    required this.onAnswer,
    required this.onSkip,
    required this.onRemove,
    required this.onRetryAction,
    this.undo,
  });

  final SrsCard card;

  /// Số thẻ còn lại trong đợt, kể cả thẻ đang mở.
  final int queued;
  final int handled;
  final int? due;
  final bool revealed;
  final bool busy;

  /// Lỗi của thao tác trên thẻ; hiện ngay dưới thẻ, không thay cả phiên.
  final String? actionError;

  /// Xem [SrsGradeFlash.token].
  final int gradeToken;
  final bool lastRemembered;

  final VoidCallback onReveal;
  final ValueChanged<bool> onAnswer;
  final VoidCallback onSkip;
  final VoidCallback onRemove;
  final Future<void> Function() onRetryAction;

  /// Nút hoàn tác lượt vừa chấm, ngay trên hàng nút chấm; `null` khi không còn gì để lấy lại.
  final Widget? undo;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);

    return Column(
      children: [
        ContentPane(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
          child: SrsSessionProgress(handled: handled, queued: queued, due: due),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: ContentPane(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      SrsFlashcard(
                          card: card, revealed: revealed, onReveal: onReveal),
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: SrsGradeFlash(
                            token: gradeToken, remembered: lastRemembered),
                      ),
                    ],
                  ),
                  if (actionError case final message?) ...[
                    AppGap.md,
                    ErrorStateView(
                        message: message,
                        compact: true,
                        onRetry: onRetryAction),
                  ],
                ],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: calm.background,
            border: Border(top: BorderSide(color: calm.cardBorder)),
          ),
          child: ContentPane(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (undo case final undo?) ...[undo, AppGap.sm],
                SrsAnswerBar(
                  progress: card.progress,
                  revealed: revealed,
                  unavailable: card.unavailable,
                  busy: busy,
                  onReveal: onReveal,
                  onAnswer: onAnswer,
                  onSkip: onSkip,
                  onRemove: onRemove,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
