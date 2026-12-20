import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../providers/progress_provider.dart';
import 'progress_panel.dart';

/// Phân tích bài học theo cấp độ và bài tập theo loại. Mỗi thanh ghi số ngay
/// cạnh nó — thanh không có số thì người học phải đoán.
class ProgressBreakdownCharts extends StatelessWidget {
  const ProgressBreakdownCharts({super.key, required this.provider});

  final ProgressProvider provider;

  @override
  Widget build(BuildContext context) {
    final breakdown = provider.breakdown;
    final calm = CalmColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgressSectionTitle('Phân tích chi tiết'),
        if (breakdown == null || (breakdown.lessonsByLevel.isEmpty && breakdown.exercisesByType.isEmpty))
          const ProgressEmptyPanel(
            icon: Icons.analytics_outlined,
            title: 'Chưa có dữ liệu phân tích',
            message: 'Bắt đầu học bài và làm bài tập để xem phân tích chi tiết',
          )
        else ...[
          if (breakdown.lessonsByLevel.isNotEmpty) ...[
            ProgressPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _PanelTitle('Bài học đã bắt đầu theo trình độ'),
                  for (final level in breakdown.lessonsByLevel)
                    _ValueBar(
                      label: level.level,
                      value: '${level.completed}/${level.total} bài',
                      ratio: level.completionRate / 100,
                      color: AppTheme.getJlptLevelColor(level.level),
                    ),
                ],
              ),
            ),
            AppGap.md,
          ],
          if (breakdown.exercisesByType.isNotEmpty)
            ProgressPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _PanelTitle('Bài tập theo loại'),
                  Text('Thanh là tỉ lệ lượt đạt; điểm trung bình ghi bên dưới.',
                      style: AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary)),
                  AppGap.md,
                  for (final type in breakdown.exercisesByType)
                    _ValueBar(
                      label: '${type.type} · ${type.count} lượt',
                      value: 'Đạt ${type.passRate.toStringAsFixed(0)}%',
                      caption: 'Điểm TB: ${type.averageScore.toStringAsFixed(1)}',
                      ratio: type.passRate / 100,
                      color: calm.green,
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(text,
          style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: CalmColors.of(context).textPrimary)),
    );
  }
}

/// Nhãn và số ở hai đầu, thanh tỉ lệ bên dưới, chú thích tuỳ chọn.
class _ValueBar extends StatelessWidget {
  const _ValueBar({required this.label, required this.value, required this.ratio, required this.color, this.caption});

  final String label;
  final String value;
  final String? caption;
  final double ratio;

  /// Màu thanh — chữ không bao giờ mang màu này.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(label, style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textPrimary)),
              Text(value, style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: calm.textPrimary)),
            ],
          ),
          AppGap.xs,
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: calm.cardBorder,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          if (caption != null) ...[
            AppGap.xs,
            Text(caption!, style: AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary)),
          ],
        ],
      ),
    );
  }
}
