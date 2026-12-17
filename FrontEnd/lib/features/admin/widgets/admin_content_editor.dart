import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_envelope.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../models/admin_content_type.dart';
import '../providers/admin_content_provider.dart';
import '../utils/admin_content_format.dart';
import 'admin_content_draft.dart';
import 'admin_examples_editor.dart';
import 'admin_feedback.dart';
import 'admin_form_dialog.dart';
import 'admin_lesson_field.dart';
import 'admin_level_field.dart';

/// Hộp thoại thêm ([item] `null`), sửa, hoặc nhân bản ([duplicate]) một mục
/// nội dung của loại đang chọn. [context] phải nằm dưới [AdminContentProvider].
Future<void> showAdminContentEditor(BuildContext context, {JsonObject? item, bool duplicate = false}) async {
  final provider = context.read<AdminContentProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final type = provider.type;

  final document = item == null ? const ViewState<JsonObject?>.data(null) : await provider.documentOf(item);
  if (document case ViewFailure(:final message)) return showAdminMessage(messenger, message, success: false);
  // Đổi loại nội dung trong lúc chờ: mục này không còn trên màn nữa.
  if (!context.mounted || provider.type != type) return;

  // Biểu mẫu chặn bấm ra ngoài để khỏi mất dữ liệu đang nhập, nhưng Esc vẫn đóng được.
  final saved = await showAppDialog<bool>(
    context: context,
    dismissOnBarrierTap: false,
    builder: (_) => _ContentEditorDialog(
      provider: provider,
      type: type,
      item: document.valueOrNull,
      duplicate: duplicate,
    ),
  );
  if (saved ?? false) {
    showAdminMessage(messenger, item != null && !duplicate ? 'Đã cập nhật nội dung.' : 'Đã tạo nội dung mới.');
  }
}

/// Form giữ ô nhập của chính nó: hộp thoại còn dựng lại trong lúc chạy hiệu
/// ứng đóng, nên huỷ ô nhập ngay khi `showAppDialog` trả kết quả là quá sớm.
class _ContentEditorDialog extends StatefulWidget {
  const _ContentEditorDialog({
    required this.provider,
    required this.type,
    required this.item,
    required this.duplicate,
  });

  final AdminContentProvider provider;
  final AdminContentType type;
  final JsonObject? item;
  final bool duplicate;

  @override
  State<_ContentEditorDialog> createState() => _ContentEditorDialogState();
}

class _ContentEditorDialogState extends State<_ContentEditorDialog> {
  late final _draft = AdminContentDraft(widget.type, item: widget.item, duplicate: widget.duplicate);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.duplicate
        ? 'Nhân bản'
        : _draft.isNew
            ? 'Thêm'
            : 'Chỉnh sửa';
    return AdminFormDialog(
      title: '$action ${widget.type.label.toLowerCase()}',
      submitLabel: _draft.isNew ? 'Tạo' : 'Lưu',
      onSubmit: () => widget.provider.save(
        _draft.toJson(),
        id: _draft.isNew ? null : adminContentItemId(widget.item),
      ),
      children: [
        for (final field in adminContentFields(widget.type)) _field(field),
        AdminLevelField(value: _draft.level, onChanged: (level) => _draft.level = level),
        if (_draft.hasLesson)
          AdminLessonField(
            loadLessons: widget.provider.lessonOptions,
            lessonId: _draft.lessonId,
            lessonTitle: _draft.lessonTitle,
            onChanged: _draft.selectLesson,
          ),
        if (adminExampleShape(widget.type) case final shape?) AdminExamplesEditor(draft: _draft, max: shape.max),
      ],
    );
  }

  Widget _field(AdminContentField field) => TextFormField(
        controller: _draft.controllers[field.key],
        maxLines: field.lines,
        keyboardType: field.number
            ? TextInputType.number
            : field.lines > 1
                ? TextInputType.multiline
                : TextInputType.text,
        decoration: InputDecoration(labelText: field.label),
        validator: field.number
            ? adminWholeNumber(1, 9999)
            : field.required
                ? adminRequired
                : null,
      );
}
