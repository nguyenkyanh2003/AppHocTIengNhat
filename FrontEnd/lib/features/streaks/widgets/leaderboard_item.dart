import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/leaderboard.dart';

/// Một dòng trên bảng xếp hạng.
///
/// Ba hạng đầu đeo huy chương tròn màu kim loại và viền thẻ cùng sắc; các hạng
/// sau chỉ là số thứ tự nhạt, để mắt dừng ở đầu bảng.
class LeaderboardItem extends StatelessWidget {
  const LeaderboardItem({
    super.key,
    required this.entry,
  });

  final LeaderboardEntry entry;

  static const _avatarMinWidth = 300.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final medal = _medalColor(entry.rank);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: CozyPanel(
        radius: 18,
        borderColor: medal?.withValues(alpha: 0.7),
        borderWidth: medal == null ? 1 : 1.5,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        // Điện thoại rất hẹp thì bỏ ảnh đại diện, nhường chỗ cho tên và số liệu.
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              SizedBox(width: 40, child: Center(child: _RankMark(rank: entry.rank, medal: medal))),
              const SizedBox(width: AppSpacing.sm),
              if (constraints.maxWidth >= _avatarMinWidth) ...[
                _Avatar(entry: entry),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.currentStreak} ngày liên tiếp · Cấp ${entry.level}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${entry.totalXP}',
                    style: AppTypography.heroDisplay(size: AppTypography.subtitle, color: colors.primaryStrong),
                  ),
                  Text(
                    'XP',
                    style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color? _medalColor(int rank) => switch (rank) {
        1 => AppColors.medalGold,
        2 => AppColors.medalSilver,
        3 => AppColors.medalBronze,
        _ => null,
      };
}

/// Huy chương tròn cho ba hạng đầu, số thứ tự nhạt cho các hạng sau.
class _RankMark extends StatelessWidget {
  const _RankMark({required this.rank, required this.medal});

  final int rank;
  final Color? medal;

  @override
  Widget build(BuildContext context) {
    final medal = this.medal;
    if (medal == null) {
      return Text(
        '$rank',
        style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: context.colors.textDisabled),
      );
    }
    // Nền kim loại giữ nguyên ở cả hai chế độ, nên chữ trên đó là mực cố định.
    return Semantics(
      label: 'Hạng $rank',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 34,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: medal,
            border: Border.all(color: Color.lerp(medal, AppColors.ink, 0.25)!, width: 2),
          ),
          child: Center(
            child: MediaQuery.withNoTextScaling(
              child: Text(
                '$rank',
                style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w900, color: AppColors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final initial = Text(
      entry.avatarInitial,
      style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.primaryStrong),
    );
    final avatar = entry.avatar;
    return CircleAvatar(
      radius: 20,
      backgroundColor: colors.tint,
      child: avatar == null
          ? initial
          : ClipOval(
              child: Image.network(
                avatar,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => initial,
              ),
            ),
    );
  }
}
