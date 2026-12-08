import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/grammar.dart';

/// Một dòng trong danh sách ngữ pháp: cấp độ, tiêu đề, nghĩa và lượt xem.
class GrammarCard extends StatelessWidget {
  const GrammarCard({super.key, required this.grammar, required this.onTap});

  final Grammar grammar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = grammar.title.isNotEmpty ? grammar.title : grammar.pattern;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: onTap,
        radius: 18,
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
                      LevelBadge(grammar.level, compact: true),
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
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
                AppGap.xs,
                Semantics(
                  label: '${grammar.viewCount} lượt xem',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LineIcon(CozyIcon.eye, size: 14, color: colors.textSecondary),
                      const SizedBox(width: 3),
                      Text(
                        '${grammar.viewCount}',
                        style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
