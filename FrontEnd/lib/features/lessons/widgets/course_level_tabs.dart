import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/lesson_level.dart';

/// Ba ô chọn trình độ của lộ trình (N5 · N4 · N3), mỗi ô một dòng phụ.
///
/// Lộ trình luôn thuộc về **một** trình độ, nên không có ô "Mọi trình độ".
class CourseLevelTabs extends StatelessWidget {
  const CourseLevelTabs({
    super.key,
    required this.selected,
    required this.userLevel,
    required this.onChanged,
    this.selectedMeta,
  });

  final String? selected;

  /// Trình độ trong hồ sơ đã chuẩn hoá; `null` khi hồ sơ chưa có.
  final String? userLevel;
  final ValueChanged<String> onChanged;

  /// Dòng phụ của ô đang chọn ("6/12 bài"); để trống khi lộ trình chưa tải xong.
  final String? selectedMeta;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Trình độ',
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, level) in kLessonLevels.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: () {
                final isSelected = level == selected;
                final meta = isSelected
                    ? selectedMeta ?? ''
                    : level == userLevel
                        ? 'Của bạn'
                        : 'Xem';
                return Semantics(
                  selected: isSelected,
                  button: true,
                  label: '$level${level == userLevel ? ', trình độ của bạn' : ''}',
                  excludeSemantics: true,
                  onTap: isSelected ? null : () => onChanged(level),
                  child: Material(
                    color: isSelected ? colors.surface : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: isSelected ? colors.action : colors.border, width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      // Bấm lại cấp đang chọn không làm gì: nạp lại y hệt chỉ làm màn nháy.
                      onTap: isSelected ? null : () => onChanged(level),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: AppSpacing.sm),
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(level,
                                style:
                                    AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.textPrimary)),
                            if (meta.isNotEmpty)
                              Text(meta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.ui(
                                      size: AppTypography.caption,
                                      weight: FontWeight.w700,
                                      color: colors.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }(),
            ),
          ],
        ],
      ),
    );
  }
}
