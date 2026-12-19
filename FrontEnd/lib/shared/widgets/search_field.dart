import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import 'line_icon.dart';

/// Ô tìm kiếm phía server, dùng chung cho mọi danh sách: gửi từ khoá khi ngừng
/// gõ một nhịp, hoặc ngay khi bấm Enter.
///
/// Đổi [key] để xoá trắng ô khi phạm vi tìm đổi (sang loại nội dung khác).
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onSearch, this.initial = ''});

  final String hint;

  /// Từ khoá đã bỏ khoảng trắng hai đầu. Chuỗi rỗng là bỏ tìm.
  final ValueChanged<String> onSearch;

  /// Từ khoá danh sách đang lọc lúc mở màn; ô trống trong khi danh sách vẫn bị
  /// lọc thì người dùng không hiểu vì sao thiếu mục.
  final String initial;

  /// Đủ dài để gõ tiếng Nhật qua bộ gõ không bắn một request mỗi phím.
  static const debounce = Duration(milliseconds: 400);

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _controller = TextEditingController(text: widget.initial);
  late String _sent = widget.initial.trim();
  Timer? _timer;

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
    _timer = Timer(SearchField.debounce, _send);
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
        prefixIcon: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LineIcon(CozyIcon.search, size: 20),
        ),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Xoá tìm kiếm',
                icon: const LineIcon(CozyIcon.close, size: 18),
                onPressed: _clear,
              ),
      ),
    );
  }
}
