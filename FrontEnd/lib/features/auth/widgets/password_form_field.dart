import 'package:flutter/material.dart';

/// Ô nhập mật khẩu có nút ẩn hiện. Trạng thái ẩn hiện thuộc về chính ô này nên
/// màn hình không phải giữ một cờ cho mỗi ô.
class PasswordFormField extends StatefulWidget {
  const PasswordFormField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.prefixIcon,
    required this.validator,
    this.hintText,
    this.helperText,
    this.border,
    this.decorate,
  });

  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final String? helperText;
  final IconData prefixIcon;
  final FormFieldValidator<String> validator;
  /// `null` thì theo viền chung của theme (ô nền kem, không viền).
  final InputBorder? border;

  /// Dựng trang trí riêng quanh nút ẩn hiện (ô kiểu dòng kẻ của màn đăng ký);
  /// `null` là ô viền thường.
  final InputDecoration Function(BuildContext context, Widget toggle)? decorate;

  @override
  State<PasswordFormField> createState() => _PasswordFormFieldState();
}

class _PasswordFormFieldState extends State<PasswordFormField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final toggle = IconButton(
      tooltip: _obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      onPressed: () => setState(() => _obscure = !_obscure),
    );
    final decorate = widget.decorate;
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      decoration: decorate != null ? decorate(context, toggle) : InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        helperText: widget.helperText,
        prefixIcon: Icon(widget.prefixIcon),
        border: widget.border,
        suffixIcon: toggle,
      ),
      validator: widget.validator,
    );
  }
}
