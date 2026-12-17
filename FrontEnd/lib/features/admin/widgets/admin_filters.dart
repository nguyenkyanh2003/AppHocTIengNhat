import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../lessons/models/lesson_level.dart';

/// Hàng chip lọc cuộn ngang, chọn đúng một mục.
class AdminFilterChips<T> extends StatelessWidget {
  const AdminFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.colorOf,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Màu nhận diện của một mục khi đang chọn; `null` thì theo theme.
  final Color? Function(T value)? colorOf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
        child: Row(
          children: [
            for (final (value, label) in options)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: _chip(context, value, label),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, T value, String label) {
    final isSelected = value == selected;
    final color = isSelected ? colorOf?.call(value) : null;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      selectedColor: color?.withValues(alpha: 0.3),
      labelStyle: color == null
          ? null
          : TextStyle(color: context.colors.readable(color), fontWeight: FontWeight.bold),
    );
  }
}

/// Ô tìm phía server: gửi từ khoá khi ngừng gõ một nhịp, hoặc ngay khi bấm Enter.
///
/// Đổi [key] để xoá trắng ô khi phạm vi tìm đổi (sang loại nội dung khác).
class AdminSearchField extends StatefulWidget {
  const AdminSearchField({super.key, required this.hint, required this.onSearch});

  final String hint;

  /// Chuỗi rỗng là bỏ tìm.
  final ValueChanged<String> onSearch;

  /// Đủ dài để gõ tiếng Nhật qua bộ gõ không bắn một request mỗi phím.
  static const debounce = Duration(milliseconds: 400);

  @override
  State<AdminSearchField> createState() => _AdminSearchFieldState();
}

class _AdminSearchFieldState extends State<AdminSearchField> {
  final _controller = TextEditingController();
  Timer? _timer;
  String _sent = '';

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    _timer?.cancel();
    final keyword = _controller.text.trim();
    if (keyword == _sent) return;
    _sent = keyword;
    widget.onSearch(keyword);
  }

  void _onChanged(String _) {
    setState(() {});
    _timer?.cancel();
    _timer = Timer(AdminSearchField.debounce, _send);
  }

  void _clear() {
    setState(_controller.clear);
    _send();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onChanged: _onChanged,
      onSubmitted: (_) => _send(),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(tooltip: 'Xoá tìm kiếm', icon: const Icon(Icons.clear), onPressed: _clear),
      ),
    );
  }
}

/// Nút trên thanh trên cùng, mở hộp chọn loại để lọc.
class AdminTypeFilterButton extends StatelessWidget {
  const AdminTypeFilterButton({super.key, required this.options, required this.selected, required this.onSelected});

  /// Khoá của loại và nhãn hiển thị.
  final Map<String, String> options;

  /// `null` là mọi loại.
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Lọc theo loại',
      icon: Icon(selected == null ? Icons.filter_list : Icons.filter_alt),
      onPressed: () => _pick(context),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showDialog<(String?,)>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Lọc theo loại'),
        children: [
          for (final (type, label) in [(null, 'Tất cả'), for (final entry in options.entries) (entry.key, entry.value)])
            ListTile(
              title: Text(label),
              trailing: selected == type ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(dialogContext, (type,)),
            ),
        ],
      ),
    );
    if (picked case (final type,)) onSelected(type);
  }
}

/// Hàng chip lọc theo cấp JLPT; `null` là mọi cấp.
class AdminLevelFilter extends StatelessWidget {
  const AdminLevelFilter({super.key, required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => AdminFilterChips<String?>(
        options: [(null, 'Mọi cấp'), for (final level in kJlptLevels) (level, level)],
        selected: selected,
        onSelected: onSelected,
        colorOf: (level) => level == null ? null : AppTheme.getJlptLevelColor(level),
      );
}

/// "Đang hiện 50 / 5416 mục": danh sách tải theo trang nên số dòng đang có
/// không phải số mục khớp bộ lọc.
class AdminCountLine extends StatelessWidget {
  const AdminCountLine({super.key, required this.shown, required this.total});

  final int shown;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            'Đang hiện $shown / $total mục',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
          ),
        ),
      );
}
