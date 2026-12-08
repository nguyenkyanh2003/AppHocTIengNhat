import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/notebook.dart';
import 'notebook_type_badge.dart';

/// Chọn loại ghi chú; mỗi loại một màu, giống màu của mục học tương ứng.
class NotebookTypePicker extends StatelessWidget {
  const NotebookTypePicker({super.key, required this.selected, required this.onSelected});

  final NoteType selected;
  final ValueChanged<NoteType> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Loại ghi chú'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final type in NoteType.values)
              ChoiceChip(
                label: Text(type.label),
                selected: selected == type,
                onSelected: (picked) {
                  if (picked) onSelected(type);
                },
                showCheckmark: false,
                selectedColor: type.color.withValues(alpha: context.colors.isDark ? 0.24 : 0.16),
                side: BorderSide(color: selected == type ? context.colors.readable(type.color) : context.colors.border),
                labelStyle: AppTypography.ui(
                  size: AppTypography.bodySmall,
                  weight: selected == type ? FontWeight.w800 : FontWeight.w600,
                  color: selected == type ? context.colors.readable(type.color) : context.colors.textPrimary,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
