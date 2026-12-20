import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_tokens.dart';

/// Biểu đồ một chỉ số theo ngày.
class AdminAnalyticsChart extends StatelessWidget {
  const AdminAnalyticsChart({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.labels,
    required this.values,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> labels;
  final List<num> values;

  @override
  Widget build(BuildContext context) {
    final count = values.length < labels.length ? values.length : labels.length;
    final maxValue = values.isEmpty
        ? 1.0
        : values
            .fold<num>(0, (max, value) => value > max ? value : max)
            .toDouble();
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(AppTypography.caption) * 1.4;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: context.colors.readable(color)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (count == 0)
              const SizedBox(
                height: 80,
                child:
                    Center(child: Text('Chưa có dữ liệu trong giai đoạn này.')),
              )
            else
              LayoutBuilder(builder: (context, constraints) {
                // Ít ngày trên màn rộng thì trải đều; nhiều ngày thì cuộn ngang.
                final slot = math.max(46.0, constraints.maxWidth / count);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: SizedBox(
                    width: count * slot,
                    height: 8 + 95 + 8 + labelHeight * 2,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(count, (index) {
                        final normalized =
                            maxValue == 0 ? 0.0 : values[index] / maxValue;
                        return SizedBox(
                          width: slot,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: labelHeight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('${values[index].round()}',
                                      style: AppTypography.ui(size: AppTypography.caption)),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                width: 24,
                                // Ngày bằng 0 không có cột; ngày có số thì cao tối thiểu 8 để còn thấy.
                                height: values[index] == 0 ? 0 : 8 + normalized * 95,
                                decoration: BoxDecoration(
                                  color: context.colors
                                      .readable(color)
                                      .withValues(alpha: 0.8),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              SizedBox(
                                height: labelHeight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _shortDate(labels[index]),
                                    style: AppTypography.ui(size: AppTypography.caption),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  String _shortDate(String value) {
    final date = DateTime.tryParse(value);
    return date == null ? value : '${date.day}/${date.month}';
  }
}
