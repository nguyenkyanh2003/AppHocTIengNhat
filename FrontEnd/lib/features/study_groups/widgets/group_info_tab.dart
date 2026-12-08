import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/study_group.dart';
import '../providers/study_group_provider.dart';

/// Tab thông tin chung và số liệu hoạt động.
class GroupInfoTab extends StatelessWidget {
  const GroupInfoTab({super.key, required this.group});

  final StudyGroup group;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyGroupProvider>();
    final createdAt = group.createdAt;

    final colors = context.colors;
    final description = group.description;
    final rows = [
      if (createdAt != null) (Icons.calendar_today_outlined, 'Ngày tạo', _formatDate(createdAt)),
      (Icons.person_outline, 'Người tạo', group.creatorName ?? group.creatorUsername ?? 'Không rõ'),
      (Icons.people_outline, 'Số thành viên', '${group.memberCount}/${group.maxMembers}'),
    ];

    return ListView(
      padding: AppSpacing.page,
      children: [
        if (description != null && description.isNotEmpty) ...[
          const SectionLabel('Mô tả'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            description,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.55),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        const SectionLabel('Thông tin nhóm'),
        const SizedBox(height: AppSpacing.sm),
        CozyPanel(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          child: Column(
            children: [
              for (final (index, (icon, label, value)) in rows.indexed) ...[
                if (index > 0) const Divider(),
                _InfoRow(icon: icon, label: label, value: value),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel('Thống kê hoạt động'),
        const SizedBox(height: AppSpacing.sm),
        // Khối riêng: thống kê lỗi thì chỉ khối này báo lỗi, thông tin nhóm vẫn hiện.
        AsyncView<GroupStats>(
          state: provider.statsOf(group.id),
          compact: true,
          onRetry: () => provider.loadGroupDetail(group.id),
          builder: (context, stats) => DoneStatRow(stats: [
            DoneStat('${stats.memberCount}', 'Thành viên'),
            DoneStat('${stats.adminCount}', 'Quản trị'),
            DoneStat('${stats.activeMembers}', 'Hoạt động 24h'),
          ]),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(label, style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
