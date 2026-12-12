import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/grammar.dart';

/// Một dòng trong danh sách ngữ pháp: tiêu đề, nghĩa, và cấp độ khi danh sách
/// trộn nhiều cấp ([showLevel]).
class GrammarCard extends StatelessWidget {
  const GrammarCard({super.key, required this.grammar, required this.onTap, this.showLevel = false});

  final Grammar grammar;
  final VoidCallback onTap;
  final bool showLevel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = grammar.title.isNotEmpty ? grammar.title : grammar.pattern;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: onTap,
        radius: AppRadius.lg,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.md, AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (showLevel) LevelBadge(grammar.level, compact: true),
                      Text(
                        title,
                        style: AppTypography.ui(
                            size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                      ),
                    ],
                  ),
                  AppGap.xs,
                  Text(
                    grammar.meaning,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.45),
                  ),
                ],
              ),
            ),
            AppGap.sm,
            LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
          ],
        ),
      ),
    );
  }
}
