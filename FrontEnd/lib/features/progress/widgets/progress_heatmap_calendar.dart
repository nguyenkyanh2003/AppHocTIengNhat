import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../models/dashboard.dart';
import '../providers/progress_provider.dart';
import 'progress_panel.dart';

/// Lịch hoạt động năm nay dạng ô màu.
class ProgressHeatmapCalendar extends StatelessWidget {
  const ProgressHeatmapCalendar({super.key, required this.provider});

  final ProgressProvider provider;

  @override
  Widget build(BuildContext context) {
    final heatmap = provider.heatmap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgressSectionTitle('Lịch học tập'),
        if (heatmap.isEmpty)
          const ProgressEmptyPanel(
            icon: Icons.calendar_month_outlined,
            title: 'Chưa có lịch sử học tập',
            message: 'Học tập đều đặn để xây dựng lịch sử của bạn',
          )
        else
          ProgressPanel(child: ProgressHeatmapGrid(heatmap: heatmap)),
      ],
    );
  }
}

/// Ô lịch năm nay kèm trục và chú giải. Màu từng mức lấy từ
/// `context.colors.heatmap`, ô và chú giải dùng cùng một nguồn nên không thể
/// lệch nhau.
///
/// Mỗi cột là một tuần từ thứ Hai, có nhãn tháng ở tuần chứa ngày mùng một và
/// nhãn thứ ở lề trái; lịch chỉ vẽ tới tuần này và mở sẵn ở phía hôm nay.
class ProgressHeatmapGrid extends StatelessWidget {
  const ProgressHeatmapGrid({super.key, required this.heatmap, this.now});

  final List<HeatmapData> heatmap;

  /// Chỉ test truyền vào để cố định ngày.
  final DateTime? now;

  static const double _cell = 12;
  static const double _gap = 2;
  static const double _pitch = _cell + _gap;
  static const double _header = 18;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildGrid(context),
        AppGap.md,
        _buildLegend(context),
      ],
    );
  }

  Widget _buildGrid(BuildContext context) {
    final calm = CalmColors.of(context);
    final axisStyle = AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary);
    final today = now ?? DateTime.now();
    final startOfYear = DateTime(today.year, 1, 1);
    // Cột đầu bắt đầu từ thứ Hai của tuần chứa ngày 1/1.
    final firstMonday = DateTime(today.year, 1, 1 - (startOfYear.weekday - 1));
    final todayDate = DateTime(today.year, today.month, today.day);
    final weeks = todayDate.difference(firstMonday).inDays ~/ 7 + 1;
    final byDate = {for (final day in heatmap) day.date: day};

    Widget weekColumn(int week) {
      final monday = DateTime(firstMonday.year, firstMonday.month, firstMonday.day + week * 7);
      // Nhãn tháng ở tuần có ngày mùng một (tuần đầu thì luôn ghi tháng 1).
      final monthStart = [
        for (var day = 0; day < 7; day++) DateTime(monday.year, monday.month, monday.day + day),
      ].where((date) => date.year == today.year && date.day == 1).firstOrNull;

      return SizedBox(
        width: _pitch,
        child: Column(
          children: [
            SizedBox(
              height: _header,
              child: monthStart == null
                  ? null
                  : OverflowBox(
                      maxWidth: 40,
                      alignment: Alignment.centerLeft,
                      child: Text('T${monthStart.month}', style: axisStyle, softWrap: false),
                    ),
            ),
            for (var weekday = 0; weekday < 7; weekday++) _dayCell(context, monday, weekday, todayDate, byDate),
          ],
        ),
      );
    }

    return SizedBox(
      height: _header + 7 * _pitch,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Lề trái: thứ của từng hàng, ghi cách một hàng cho thoáng.
          SizedBox(
            width: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: _header),
                for (var weekday = 0; weekday < 7; weekday++)
                  SizedBox(
                    height: _pitch,
                    child: weekday.isEven && weekday < 6
                        ? OverflowBox(
                            maxHeight: 24,
                            alignment: Alignment.centerLeft,
                            child: Text('T${weekday + 2}', style: axisStyle, softWrap: false),
                          )
                        : null,
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              // Mở sẵn ở tuần này: cột 0 là tuần gần nhất, nằm sát mép phải.
              reverse: true,
              itemCount: weeks,
              itemBuilder: (context, index) => weekColumn(weeks - 1 - index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(
    BuildContext context,
    DateTime monday,
    int weekday,
    DateTime today,
    Map<String, HeatmapData> byDate,
  ) {
    final date = DateTime(monday.year, monday.month, monday.day + weekday);
    if (date.year != today.year || date.isAfter(today)) {
      return const SizedBox(width: _pitch, height: _pitch);
    }
    final data = byDate[DateFormat('yyyy-MM-dd').format(date)];
    final label = DateFormat('dd/MM/yyyy').format(date);

    return Padding(
      padding: const EdgeInsets.all(_gap / 2),
      child: Tooltip(
        message: data != null ? '$label\n${data.count} hoạt động' : label,
        child: Container(
          width: _cell,
          height: _cell,
          decoration: BoxDecoration(
            color: context.colors.heatmap(data?.intensity ?? 0),
            borderRadius: const BorderRadius.all(Radius.circular(AppSpacing.xs / 2)),
          ),
        ),
      ),
    );
  }

  Widget _buildLegend(BuildContext context) {
    final style = AppTypography.ui(size: AppTypography.caption, color: CalmColors.of(context).textSecondary);
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Ít', style: style),
            AppGap.sm,
            for (var level = 0; level < 5; level++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gap),
                child: Container(
                  width: _cell,
                  height: _cell,
                  decoration: BoxDecoration(
                    color: context.colors.heatmap(level),
                    borderRadius: const BorderRadius.all(Radius.circular(AppSpacing.xs / 2)),
                  ),
                ),
              ),
            AppGap.sm,
            Text('Nhiều', style: style),
          ],
        ),
      ),
    );
  }
}
