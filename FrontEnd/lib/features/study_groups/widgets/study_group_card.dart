import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/study_group_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/study_group.dart';

/// Một nhóm trong danh sách.
class StudyGroupCard extends StatelessWidget {
  const StudyGroupCard({
    super.key,
    required this.group,
    required this.isMyGroup,
  });

  final StudyGroup group;
  final bool isMyGroup;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = auth.user?.id;
    final isMember = currentUserId != null && group.isMember(currentUserId);

    final colors = context.colors;
    final description = group.description;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        radius: 18,
        onTap: () => context.push('/study-groups/${group.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundImage: group.avatar == null ? null : NetworkImage(group.avatar!),
                  backgroundColor: colors.tint,
                  child: group.avatar == null ? Icon(Icons.groups_outlined, color: colors.primaryStrong) : null,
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                  size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                            ),
                          ),
                          if (group.isPrivate) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Tooltip(
                              message: 'Nhóm riêng tư',
                              child: LineIcon(CozyIcon.lock, size: 16, color: colors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${group.levelDisplay} · ${group.memberCountDisplay}',
                        style: AppTypography.ui(
                            size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (!isMember)
                  CozyOutlineButton(
                    label: 'Tham gia',
                    leadingIcon: CozyIcon.plus,
                    height: 40,
                    fontSize: AppTypography.bodySmall,
                    onPressed: () => _joinGroup(context, group.id),
                  )
                else
                  const SoftPill('Đã tham gia'),
              ],
            ),
            if (description != null && description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.45),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Tham gia xong provider tự tải lại hai danh sách nhóm.
  Future<void> _joinGroup(BuildContext context, String groupId) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<StudyGroupProvider>().joinGroup(groupId);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Đã tham gia nhóm thành công!')));
  }
}
