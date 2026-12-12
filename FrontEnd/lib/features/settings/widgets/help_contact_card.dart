import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import 'help_dialogs.dart';

/// Các kênh liên hệ.
class HelpContactCard extends StatelessWidget {
  const HelpContactCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      radius: 22,
      color: colors.tint,
      borderColor: colors.primary.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconSquare(Icons.chat_bubble_outline, size: 44),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vẫn cần trợ giúp?',
                      style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Gửi câu hỏi cho quản trị viên. Câu trả lời hiện ở thẻ Báo cáo của tôi trong mục Báo lỗi.',
                      style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: CozyPrimaryButton(
              label: 'Gửi câu hỏi',
              trailingIcon: CozyIcon.arrowRight,
              height: 48,
              fontSize: AppTypography.body,
              onPressed: () => showHelpQuestionDialog(context),
            ),
          ),
        ],
      ),
    );
  }
}
