import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/notebook.dart';
import '../providers/notebook_provider.dart';
import '../widgets/notebook_type_badge.dart';

class NotebookDetailScreen extends StatefulWidget {
  const NotebookDetailScreen({super.key, required this.noteId});

  final String noteId;

  @override
  State<NotebookDetailScreen> createState() => _NotebookDetailScreenState();
}

class _NotebookDetailScreenState extends State<NotebookDetailScreen> {
  @override
  void initState() {
    super.initState();
    _loadAfterFrame();
  }

  @override
  void didUpdateWidget(NotebookDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.noteId != widget.noteId) _loadAfterFrame();
  }

  /// Sau khung hình: đang dựng cây thì provider chưa được phép báo thay đổi.
  void _loadAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => context.read<NotebookProvider>().loadDetail(widget.noteId);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotebookProvider>().detailOf(widget.noteId);
    return AppScaffold(
      title: 'Chi tiết ghi chú',
      actions: [
        if (state.hasData) ...[
          // Lưu xong provider tự cập nhật chi tiết đang mở, nên không cần tải lại.
          IconButton(
            tooltip: 'Sửa ghi chú',
            icon: const LineIcon(CozyIcon.pencil, size: 22),
            onPressed: () => context.push('/notebook/${widget.noteId}/edit'),
          ),
          IconButton(tooltip: 'Xoá ghi chú', icon: const Icon(Icons.delete_outline), onPressed: _confirmDelete),
        ],
      ],
      body: ContentWidthLimit(
        child: AsyncView<Notebook>(
          state: state,
          onRetry: _load,
          builder: (context, note) => _NoteView(note: note),
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác nhận xoá'),
        content: const Text('Bạn có chắc chắn muốn xoá ghi chú này?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Huỷ')),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorStrong),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final error = await context.read<NotebookProvider>().delete(widget.noteId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error ?? 'Đã xoá ghi chú'),
      backgroundColor: error == null ? AppColors.successStrong : AppColors.errorStrong,
    ));
    if (error == null) Navigator.pop(context);
  }
}

class _NoteView extends StatelessWidget {
  const _NoteView({required this.note});

  final Notebook note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final updated = note.updatedAt;
    final time = '${updated.day}/${updated.month}/${updated.year} '
        '${updated.hour}:${updated.minute.toString().padLeft(2, '0')}';
    return SingleChildScrollView(
      padding: AppSpacing.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NotebookTypeBadge(type: note.type),
          const SizedBox(height: AppSpacing.md),
          Text(note.title, style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cập nhật: $time',
            style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Nội dung đặt trên tờ giấy riêng, dòng thưa như trang sổ tay.
          SizedBox(
            width: double.infinity,
            child: CozyPanel(
              radius: 18,
              padding: const EdgeInsets.all(AppSpacing.lg + 2),
              child: SelectableText(
                note.content,
                style: AppTypography.ui(size: AppTypography.body, color: colors.textPrimary, height: 1.7),
              ),
            ),
          ),
          if (note.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionLabel('Thẻ'),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [for (final tag in note.tags) SoftPill('#$tag', outlined: true)],
            ),
          ],
        ],
      ),
    );
  }
}
