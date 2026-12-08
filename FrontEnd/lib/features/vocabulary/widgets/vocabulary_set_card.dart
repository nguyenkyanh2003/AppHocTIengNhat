import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/vocabulary_set.dart';

/// Thẻ một bộ từ vựng: biểu tượng chủ đề, tên bộ và tiến độ đã học.
class VocabularySetCard extends StatelessWidget {
  const VocabularySetCard({super.key, required this.set, this.onTap});

  final VocabularySet set;
  final VoidCallback? onTap;

  /// Biểu tượng theo nhóm trong mã bộ (`N5.food.1` → `food`,
  /// `N3.1.v.2` → `v`). Nhóm lạ dùng biểu tượng chung.
  static const Map<String, IconData> _icons = {
    'greet': Icons.waving_hand_outlined,
    'people': Icons.people_outline,
    'body': Icons.favorite_outline,
    'food': Icons.restaurant_outlined,
    'home': Icons.home_outlined,
    'clothes': Icons.checkroom_outlined,
    'school': Icons.school_outlined,
    'work': Icons.work_outline,
    'shop': Icons.shopping_bag_outlined,
    'travel': Icons.directions_transit_outlined,
    'time': Icons.schedule_outlined,
    'number': Icons.pin_outlined,
    'nature': Icons.wb_sunny_outlined,
    'hobby': Icons.sports_esports_outlined,
    'comm': Icons.mail_outline,
    'country': Icons.public_outlined,
    'society': Icons.gavel_outlined,
    'action': Icons.directions_run_outlined,
    'quality': Icons.tune_outlined,
    'feeling': Icons.sentiment_satisfied_outlined,
    'function': Icons.link_outlined,
    'n': Icons.label_outline,
    'v': Icons.bolt_outlined,
    'adj': Icons.palette_outlined,
    'adv': Icons.speed_outlined,
    'other': Icons.link_outlined,
  };

  IconData get _icon {
    final segments = set.id.split('.');
    // Mã ở N3–N1 có thêm độ khó: `N3.1.v.2` → nhóm là đoạn áp chót.
    final group = segments.length > 3 ? segments[2] : segments[1];
    return _icons[group] ?? Icons.menu_book_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final levelColor = AppColors.jlptLevels[set.level] ?? AppColors.vocabulary;
    final done = set.isCompleted;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: onTap,
        radius: 18,
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
        child: Row(
          children: [
            // Bộ đã học xong được "đóng dấu" như trang sổ đã ôn hết.
            if (done)
              const SizedBox.square(dimension: 48, child: Center(child: HankoStamp('済', size: 40)))
            else
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: levelColor.withValues(alpha: colors.isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_icon, size: 24, color: colors.readable(levelColor)),
              ),
            AppGap.md,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    set.displayTitle,
                    style: AppTypography.ui(
                        size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppGap.xs,
                  Text(
                    '${set.learnedCount}/${set.wordCount} từ đã học',
                    style: AppTypography.ui(size: AppTypography.caption + 1, color: colors.textSecondary),
                  ),
                  AppGap.sm,
                  SoftProgressBar(value: set.progress, fill: done ? colors.ok : colors.primary, height: 6),
                ],
              ),
            ),
            AppGap.xs,
            LineIcon(CozyIcon.chevronRight, size: 20, color: colors.textDisabled),
          ],
        ),
      ),
    );
  }
}
