import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';

/// Một mục nội dung của bài ngữ pháp: nhãn mục nhỏ, nội dung trên tờ giấy.
class GrammarDetailSection extends StatelessWidget {
  const GrammarDetailSection({
    super.key,
    required this.title,
    required this.content,
  });

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(title),
        const SizedBox(height: AppSpacing.sm),
        CozyPanel(
          radius: 18,
          child: Container(
            width: double.infinity,
            alignment: Alignment.centerLeft,
            child: Text(
              content,
              style: AppTypography.ui(size: AppTypography.body, color: colors.textPrimary, height: 1.65),
            ),
          ),
        ),
      ],
    );
  }
}
