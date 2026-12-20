import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/offline_cache.dart';

/// Thẻ bật/tắt dùng nội dung đã tải khi mất mạng. Tiêu đề giữ nguyên ở cả hai
/// trạng thái — công tắc nói bật hay tắt, dòng dưới nói bật/tắt thì ra sao.
class OfflineStatusCard extends StatelessWidget {
  const OfflineStatusCard({super.key, required this.enabled, required this.onChanged});

  final bool enabled;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      radius: 22,
      color: enabled ? colors.tint : null,
      borderColor: enabled ? colors.primary.withValues(alpha: 0.35) : null,
      child: Row(
        children: [
          IconSquare(enabled ? Icons.wifi_off_rounded : Icons.wifi_rounded, size: 48),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mất mạng thì mở bản đã tải',
                  style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  enabled
                      ? 'Đang bật: không vào được máy chủ thì app mở nội dung đã tải về máy.'
                      : 'Đang tắt: không vào được máy chủ thì app báo lỗi, không mở bản đã tải.',
                  style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Switch(value: enabled, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Dung lượng và lần cập nhật gần nhất của bản đã tải.
class OfflineCacheInfoCard extends StatelessWidget {
  const OfflineCacheInfoCard({super.key, required this.status});

  final OfflineCacheStatus status;

  @override
  Widget build(BuildContext context) {
    return CozyPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: const IconSquare(Icons.inventory_2_outlined),
            title: Text('${status.items} gói nội dung'),
            subtitle: Text(_formatBytes(status.bytes)),
          ),
          const Divider(indent: 64),
          ListTile(
            leading: const IconSquare(Icons.schedule),
            title: const Text('Cập nhật gần nhất'),
            subtitle: Text(_formatDate(status.lastSync)),
          ),
        ],
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String _formatDate(DateTime? value) {
    if (value == null) return 'Chưa tải lần nào';
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)} ${two(value.day)}/${two(value.month)}/${value.year}';
  }
}

/// Hỏi trình độ và nhóm nội dung cần tải; `null` là người dùng huỷ. [level] là
/// trình độ của người học, chọn sẵn.
Future<OfflineContentSelection?> showOfflineDownloadDialog(BuildContext context, {String? level}) {
  var selection = OfflineContentSelection(
    level: OfflineContentSelection.levels.contains(level) ? level! : OfflineContentSelection.levels.first,
  );
  return showAppDialog<OfflineContentSelection>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        Widget option(String label, bool value, OfflineContentSelection Function(bool) change) =>
            CheckboxListTile(
              value: value,
              onChanged: (checked) => setDialogState(() => selection = change(checked ?? false)),
              title: Text(label),
            );
        return AlertDialog(
          title: const Text('Chọn nội dung tải về máy'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                CozySegmentTabs<String>(
                  expand: true,
                  semanticLabel: 'Trình độ',
                  options: [for (final level in OfflineContentSelection.levels) (level, level)],
                  selected: selection.level,
                  onChanged: (level) => setDialogState(() => selection = selection.copyWith(level: level)),
                ),
                AppGap.sm,
                option('Bài học', selection.lessons, (on) => selection.copyWith(lessons: on)),
                option('Từ vựng', selection.vocabulary, (on) => selection.copyWith(vocabulary: on)),
                option('Kanji', selection.kanji, (on) => selection.copyWith(kanji: on)),
                option('Ngữ pháp', selection.grammar, (on) => selection.copyWith(grammar: on)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Huỷ')),
            FilledButton(
              onPressed: selection.isEmpty ? null : () => Navigator.pop(dialogContext, selection),
              child: const Text('Tải về'),
            ),
          ],
        );
      },
    ),
  );
}

/// Hỏi lại trước khi xoá toàn bộ bộ đệm.
Future<bool> confirmClearOfflineCache(BuildContext context) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Xoá bản đã tải?'),
      content: const Text('Tiến độ học không mất. Muốn học khi mất mạng thì cần tải lại.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Huỷ')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Xoá')),
      ],
    ),
  );
  return confirmed ?? false;
}
