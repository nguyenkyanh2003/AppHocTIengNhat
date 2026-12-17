import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

/// Khung chung của mọi hộp thoại biểu mẫu trong trang quản trị.
///
/// Đóng với kết quả `true` khi [onSubmit] xong. Server từ chối thì giữ hộp thoại
/// và hiện lỗi tại chỗ: đóng lại là mất những gì quản trị viên vừa nhập.
class AdminFormDialog extends StatefulWidget {
  const AdminFormDialog({
    super.key,
    required this.title,
    required this.onSubmit,
    required this.children,
    this.submitLabel = 'Lưu',
  });

  final String title;

  /// Chạy sau khi mọi ô đã hợp lệ; trả `null` khi xong, ngược lại là câu báo lỗi.
  final Future<String?> Function() onSubmit;
  final List<Widget> children;
  final String submitLabel;

  @override
  State<AdminFormDialog> createState() => _AdminFormDialogState();
}

class _AdminFormDialogState extends State<AdminFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _failure;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final failure = await widget.onSubmit();
    if (!mounted) return;
    if (failure == null) return Navigator.pop(context, true);
    setState(() {
      _saving = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, child) in widget.children.indexed)
                  Padding(padding: EdgeInsets.only(top: index == 0 ? AppSpacing.xs : AppSpacing.md), child: child),
              ],
            ),
          ),
        ),
      ),
      actions: [
        // Nằm ngoài vùng cuộn: form dài thì lỗi ở cuối form không ai thấy.
        if (_failure case final failure?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(failure, style: TextStyle(color: context.colors.error)),
          ),
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('Huỷ')),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Ô chữ bắt buộc nhập.
String? adminRequired(String? value) => value == null || value.trim().isEmpty ? 'Vui lòng nhập' : null;

/// Ô số nguyên trong khoảng [min]–[max].
String? Function(String?) adminWholeNumber(int min, int max) => (value) {
      final number = int.tryParse(value?.trim() ?? '');
      return number == null || number < min || number > max ? 'Nhập số nguyên từ $min đến $max' : null;
    };
