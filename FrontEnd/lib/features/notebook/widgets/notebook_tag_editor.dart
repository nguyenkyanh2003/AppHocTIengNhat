import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';

/// Nhập và gỡ các thẻ của một ghi chú.
class NotebookTagEditor extends StatelessWidget {
  const NotebookTagEditor({
    super.key,
    required this.controller,
    required this.tags,
    required this.onAdd,
    required this.onRemove,
  });

  final TextEditingController controller;
  final List<String> tags;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Thẻ'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(hintText: 'Nhập thẻ...'),
                textInputAction: TextInputAction.done,
                onSubmitted: onAdd,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Thêm thẻ',
              onPressed: () => onAdd(controller.text),
              icon: const LineIcon(CozyIcon.plus, size: 22),
              style: IconButton.styleFrom(
                backgroundColor: context.colors.action,
                foregroundColor: context.colors.onAction,
                fixedSize: const Size(48, 48),
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (tags.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in tags)
                InputChip(
                  label: Text('#$tag'),
                  onDeleted: () => onRemove(tag),
                  deleteIcon: const LineIcon(CozyIcon.close, size: 16),
                  deleteButtonTooltipMessage: 'Gỡ thẻ $tag',
                ),
            ],
          ),
      ],
    );
  }
}
