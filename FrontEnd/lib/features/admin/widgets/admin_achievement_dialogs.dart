import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_dialog.dart';
import '../../achievements/models/achievement.dart';
import '../../achievements/models/achievement_labels.dart';
import '../models/admin_achievement.dart';
import '../providers/admin_achievements_provider.dart';
import 'admin_feedback.dart';
import 'admin_form_dialog.dart';

/// Form thêm huy hiệu ([initial] null), sửa ([initial]) hoặc nhân bản
/// ([initial] kèm [asCopy]: tạo huy hiệu mới từ nội dung có sẵn).
///
/// [context] phải nằm dưới [AdminAchievementsProvider] của màn quản trị: hộp
/// thoại là route riêng nên không tự đọc được provider của màn.
Future<void> showAchievementFormDialog(
  BuildContext context, {
  Achievement? initial,
  bool asCopy = false,
}) async {
  final provider = context.read<AdminAchievementsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final editing = initial != null && !asCopy;
  final saved = await showAppDialog<bool>(
    context: context,
    dismissOnBarrierTap: false,
    builder: (_) => _AchievementFormDialog(
      initial: initial,
      asCopy: asCopy,
      onSubmit: (draft) => editing ? provider.update(initial.id, draft) : provider.create(draft),
    ),
  );
  if (saved ?? false) showAdminMessage(messenger, editing ? 'Đã cập nhật!' : 'Đã thêm thành tích mới!');
}

class _AchievementFormDialog extends StatefulWidget {
  const _AchievementFormDialog({required this.initial, required this.asCopy, required this.onSubmit});

  final Achievement? initial;
  final bool asCopy;

  /// Lưu bản nháp; trả `null` khi xong, ngược lại là câu báo lỗi.
  final Future<String?> Function(AchievementDraft draft) onSubmit;

  @override
  State<_AchievementFormDialog> createState() => _AchievementFormDialogState();
}

class _AchievementFormDialogState extends State<_AchievementFormDialog> {
  late final TextEditingController _nameVi;
  late final TextEditingController _name;
  late final TextEditingController _descriptionVi;
  late final TextEditingController _description;
  late final TextEditingController _requirement;
  late final TextEditingController _xp;
  late String _category;
  late String _rarity;
  late bool _isActive;

  String get _title {
    if (widget.initial == null) return 'Thêm thành tích';
    return widget.asCopy ? 'Nhân bản thành tích' : 'Sửa thành tích';
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    // Tên để trống thì bản sao cũng trống, không phải mỗi chữ "(bản sao)".
    String named(String? value, String copySuffix) =>
        value == null || value.isEmpty || !widget.asCopy ? value ?? '' : '$value $copySuffix';

    _nameVi = TextEditingController(text: named(initial?.displayName, '(bản sao)'));
    _name = TextEditingController(text: named(initial?.name, '(copy)'));
    _descriptionVi = TextEditingController(text: initial?.displayDescription);
    _description = TextEditingController(text: initial?.description);
    _requirement = TextEditingController(text: '${initial?.requirementValue ?? ''}');
    _xp = TextEditingController(text: '${initial?.xpReward ?? 100}');
    _category = initial?.category ?? 'vocabulary';
    _rarity = initial?.rarity ?? 'common';
    _isActive = initial?.isActive ?? true;
  }

  @override
  void dispose() {
    for (final controller in [_nameVi, _name, _descriptionVi, _description, _requirement, _xp]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<String?> _submit() => widget.onSubmit(AchievementDraft(
        nameVi: _nameVi.text,
        name: _name.text,
        descriptionVi: _descriptionVi.text,
        description: _description.text,
        // Server vẫn bắt buộc emoji `icon` nên giữ giá trị cũ, huy hiệu mới lấy
        // chiếc cúp. App vẽ icon theo nhóm, nên form không hỏi trường này.
        icon: widget.initial?.icon ?? '🏆',
        category: _category,
        requirementValue: int.parse(_requirement.text.trim()),
        xpReward: int.parse(_xp.text.trim()),
        rarity: _rarity,
        isActive: _isActive,
      ));

  @override
  Widget build(BuildContext context) {
    return AdminFormDialog(
      title: _title,
      onSubmit: _submit,
      children: [
        _text(_nameVi, 'Tên hiển thị (tiếng Việt)', validator: adminRequired),
        _text(_descriptionVi, 'Mô tả (tiếng Việt)', validator: adminRequired, lines: 2),
        _text(_name, 'Tên tiếng Anh (tuỳ chọn)'),
        _text(_description, 'Mô tả tiếng Anh (tuỳ chọn)', lines: 2),
        _options('Tiêu chí', _category, achievementCriterionLabels, (value) => _category = value),
        _text(_requirement, 'Số cần đạt', number: true, validator: adminWholeNumber(1, 1000000)),
        _text(_xp, 'XP thưởng', number: true, validator: adminWholeNumber(0, 100000)),
        _options('Độ hiếm', _rarity, achievementRarityLabels, (value) => _rarity = value),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Hiển thị với người học'),
          subtitle: const Text('Tắt để ẩn mà không xoá: người đã đạt vẫn giữ huy hiệu.'),
          value: _isActive,
          onChanged: (value) => setState(() => _isActive = value),
        ),
      ],
    );
  }

  Widget _text(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    bool number = false,
    int lines = 1,
  }) =>
      TextFormField(
        controller: controller,
        validator: validator,
        maxLines: lines,
        keyboardType: number ? TextInputType.number : null,
        decoration: InputDecoration(labelText: label),
      );

  Widget _options(String label, String value, Map<String, String> options, ValueChanged<String> onChanged) =>
      DropdownButtonFormField<String>(
        style: Theme.of(context).textTheme.bodyLarge,
        value: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final MapEntry(:key, value: text) in options.entries)
            DropdownMenuItem(value: key, child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      );
}

/// Xác nhận rồi xoá huy hiệu, nói rõ ảnh hưởng tới người đã đạt.
Future<void> confirmDeleteAchievement(BuildContext context, AdminAchievement achievement) async {
  final provider = context.read<AdminAchievementsProvider>();
  final definition = achievement.definition;
  final confirmed = await confirmAdminAction(
    context,
    title: 'Xác nhận xoá',
    message: 'Xoá thành tích "${definition.displayName}"?\n\n'
        '${achievement.unlocked} người đã mở sẽ mất huy hiệu này, XP đã cộng vẫn giữ. '
        'Muốn giữ lại cho họ, hãy sửa và tắt "Hiển thị với người học".',
    confirmLabel: 'Xoá',
    danger: true,
  );
  if (!confirmed || !context.mounted) return;
  await runAdminWrite(context, () => provider.delete(definition.id), done: 'Đã xoá thành tích!');
}
