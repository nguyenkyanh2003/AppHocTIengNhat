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
              const IconSquare(Icons.support_agent, size: 44),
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
                      'Đội ngũ hỗ trợ sẵn sàng giúp đỡ bạn 24/7',
                      style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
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
              label: 'Liên hệ hỗ trợ',
              trailingIcon: CozyIcon.arrowRight,
              height: 48,
              fontSize: AppTypography.body,
              onPressed: () => sendHelpEmail(context),
            ),
          ),
        ],
      ),
    );
  }
}
