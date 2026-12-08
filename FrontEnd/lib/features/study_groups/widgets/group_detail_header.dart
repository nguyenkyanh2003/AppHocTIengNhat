import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/study_group.dart';

/// Ảnh, tên, cấp độ và số thành viên của nhóm.
class GroupDetailHeader extends StatelessWidget {
  const GroupDetailHeader({
    super.key,
    required this.group,
    required this.isMember,
    required this.isAdmin,
    required this.isCreator,
  });

  final StudyGroup group;
  final bool isMember;
  final bool isAdmin;
  final bool isCreator;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
      child: CozyPanel(
        radius: 22,
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundImage: group.avatar == null ? null : NetworkImage(group.avatar!),
              backgroundColor: colors.tint,
              child: group.avatar == null ? Icon(Icons.groups_outlined, size: 30, color: colors.primaryStrong) : null,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          group.name,
                          style: AppTypography.heroDisplay(size: AppTypography.title, color: colors.textPrimary),
                        ),
                      ),
                      if (group.isPrivate) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Tooltip(
                          message: 'Nhóm riêng tư',
                          child: LineIcon(CozyIcon.lock, size: 18, color: colors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      SoftPill(group.levelDisplay),
                      SoftPill(group.memberCountDisplay, outlined: true),
                      if (isCreator)
                        const SoftPill('Quản lý')
                      else if (isAdmin)
                        const SoftPill('Admin'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
