import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/export_document.dart';

/// Tên, mô tả và biểu tượng của từng nhóm dữ liệu xuất được.
const exportTypeOptions = <String, (String, String, IconData)>{
  ExportType.fullStats: ('Thống kê tổng quan', 'Tiến độ, phân tích bài học và chuỗi ngày', Icons.analytics_outlined),
  ExportType.lessonProgress: ('Tiến độ bài học', 'Toàn bộ tiến độ học tập hiện có', Icons.trending_up),
  ExportType.notebook: ('Sổ tay', 'Mọi ghi chú trong sổ tay', Icons.note_alt_outlined),
  ExportType.achievements: ('Thành tích', 'Thành tích đã mở khoá và đang thực hiện', Icons.emoji_events_outlined),
  ExportType.streaks: (
    'Chuỗi ngày và XP',
    'Chuỗi ngày, toàn bộ lịch sử XP và lịch ngày học',
    Icons.local_fire_department_outlined,
  ),
  ExportType.allData: ('Toàn bộ dữ liệu', 'Gộp tất cả nhóm dữ liệu phía trên', Icons.archive_outlined),
};

/// Đầu trang xuất dữ liệu.
class ExportHeader extends StatelessWidget {
  const ExportHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      radius: 22,
      child: Row(
        children: [
          const IconSquare(Icons.download_rounded, size: 48),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sao lưu dữ liệu học tập',
                  style: AppTypography.heroDisplay(size: AppTypography.subtitle, color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Dữ liệu được lấy trực tiếp từ tài khoản tại thời điểm xuất.',
                  style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Danh sách chọn một nhóm dữ liệu; [onChanged] `null` khi đang xuất.
class ExportTypePicker extends StatelessWidget {
  const ExportTypePicker({super.key, required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final entries = exportTypeOptions.entries.toList();
    return CozyPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const Divider(indent: 64),
            RadioListTile<String>(
              value: entries[i].key,
              groupValue: selected,
              onChanged: onChanged == null ? null : (value) => onChanged(value!),
              controlAffinity: ListTileControlAffinity.trailing,
              secondary: IconSquare(entries[i].value.$3),
              title: Text(entries[i].value.$1),
              subtitle: Text(entries[i].value.$2),
            ),
          ],
        ],
      ),
    );
  }
}

/// Chọn JSON hay CSV; [onChanged] `null` khi đang xuất.
class ExportFormatPicker extends StatelessWidget {
  const ExportFormatPicker({super.key, required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: ExportFormat.json, icon: Icon(Icons.data_object), label: Text('JSON')),
        ButtonSegment(value: ExportFormat.csv, icon: Icon(Icons.table_view), label: Text('CSV')),
      ],
      selected: {selected},
      onSelectionChanged: onChanged == null ? null : (values) => onChanged(values.single),
    );
  }
}
