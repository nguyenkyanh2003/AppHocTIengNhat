import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';

/// Ô cuối danh sách phân trang: vòng xoay khi đang tải trang sau, hoặc câu báo
/// lỗi kèm nút thử lại. Danh sách đang có vẫn nằm nguyên phía trên.
///
/// Ô này đã hiện ra mà chưa có lượt tải nào chạy thì tự xin trang sau: danh sách
/// ngắn hơn màn (màn hình cao, trang ít dòng) không cuộn được, chờ cuộn thì vòng
/// xoay quay mãi.
class LoadMoreFooter extends StatefulWidget {
  const LoadMoreFooter({super.key, required this.error, required this.isLoading, required this.onLoadMore});

  /// Lỗi của lần tải thêm gần nhất; có lỗi thì chờ người dùng bấm thử lại.
  final String? error;
  final bool isLoading;
  final VoidCallback onLoadMore;

  @override
  State<LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<LoadMoreFooter> {
  @override
  void initState() {
    super.initState();
    _requestIfIdle();
  }

  @override
  void didUpdateWidget(LoadMoreFooter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _requestIfIdle();
  }

  void _requestIfIdle() {
    if (widget.isLoading || widget.error != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: widget.onLoadMore,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}
