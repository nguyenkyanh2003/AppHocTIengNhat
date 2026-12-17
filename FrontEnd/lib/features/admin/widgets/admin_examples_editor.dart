import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import 'admin_content_draft.dart';
import 'admin_form_dialog.dart';

/// Danh sách ví dụ trong form nội dung: thêm, sửa và bỏ từng ví dụ.
class AdminExamplesEditor extends StatefulWidget {
  const AdminExamplesEditor({super.key, required this.draft, required this.max});

  final AdminContentDraft draft;

  /// Số ví dụ tối đa server nhận.
  final int max;

  @override
  State<AdminExamplesEditor> createState() => _AdminExamplesEditorState();
}

class _AdminExamplesEditorState extends State<AdminExamplesEditor> {
  @override
  Widget build(BuildContext context) {
    final examples = widget.draft.examples;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Ví dụ (${examples.length}/${widget.max})', style: Theme.of(context).textTheme.titleSmall),
        for (final (index, example) in examples.indexed) _example(context, index, example),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: examples.length < widget.max ? () => setState(widget.draft.addExample) : null,
            icon: const Icon(Icons.add),
            label: const Text('Thêm ví dụ'),
          ),
        ),
      ],
    );
  }

  Widget _example(BuildContext context, int index, AdminExampleDraft example) {
    return Container(
      key: ObjectKey(example),
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
      decoration: BoxDecoration(color: context.colors.surfaceVariant, borderRadius: AppRadius.mdAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                for (final (position, field) in example.fields.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: position == 0 ? 0 : AppSpacing.sm),
                    child: TextFormField(
                      controller: example.controllers[field.key],
                      decoration: InputDecoration(labelText: field.label),
                      minLines: 1,
                      maxLines: 3,
                      validator: (value) => field.required && !example.isBlank ? adminRequired(value) : null,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Bỏ ví dụ ${index + 1}',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => widget.draft.removeExample(example)),
          ),
        ],
      ),
    );
  }
}
