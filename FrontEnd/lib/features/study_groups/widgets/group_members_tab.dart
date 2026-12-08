import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/cozy_marks.dart';
import '../providers/study_group_provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/study_group.dart';

/// Tab danh sách thành viên và thao tác phân quyền.
class GroupMembersTab extends StatelessWidget {
  const GroupMembersTab({
    super.key,
    required this.group,
    required this.currentUserId,
    required this.isAdmin,
    required this.isCreator,
    required this.groupId,
  });

  final StudyGroup group;
  final String? currentUserId;
  final bool isAdmin;
  final bool isCreator;
  final String groupId;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: AppSpacing.page,
      itemCount: group.members.length,
      itemBuilder: (context, index) {
        final member = group.members[index];
        final isCurrentUser = member.userId == currentUserId;
        final isMemberAdmin = member.isAdmin;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: CozyPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: CircleAvatar(
                backgroundImage:
                    member.avatar != null ? NetworkImage(member.avatar!) : null,
                backgroundColor: context.colors.surfaceVariant,
                child: member.avatar == null
                    ? Text(
                        (member.fullName ?? member.username ?? 'U')[0]
                            .toUpperCase(),
                      )
                    : null,
              ),
              title: Text(member.fullName ?? member.username ?? 'User'),
              subtitle: Text(member.email ?? ''),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isMemberAdmin) const SoftPill('Admin'),
                  if (isAdmin && !isCurrentUser)
                    PopupMenuButton(
                      itemBuilder: (context) => [
                        if (!isMemberAdmin)
                          const PopupMenuItem(
                            value: 'promote',
                            child: Row(
                              children: [
                                Icon(Icons.arrow_upward, size: 18),
                                SizedBox(width: 8),
                                Text('Promote lên Admin'),
                              ],
                            ),
                          ),
                        if (isMemberAdmin && isCreator)
                          const PopupMenuItem(
                            value: 'demote',
                            child: Row(
                              children: [
                                Icon(Icons.arrow_downward, size: 18),
                                SizedBox(width: 8),
                                Text('Demote về Member'),
                              ],
                            ),
                          ),
                        PopupMenuItem(
                          value: 'kick',
                          child: Row(
                            children: [
                              Icon(Icons.remove_circle,
                                  size: 18,
                                  color: context.colors.readable(Colors.red)),
                              const SizedBox(width: 8),
                              Text('Kick khỏi nhóm',
                                  style: TextStyle(
                                      color:
                                          context.colors.readable(Colors.red))),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (value) => _handleMemberAction(
                        context,
                        value.toString(),
                        member.userId,
                        member.fullName ?? 'thành viên',
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleMemberAction(BuildContext context, String action,
      String userId, String userName) async {
    final provider = context.read<StudyGroupProvider>();
    final messenger = ScaffoldMessenger.of(context);
    void report(String? error, String done) =>
        messenger.showSnackBar(SnackBar(content: Text(error ?? done)));

    switch (action) {
      case 'promote':
        report(await provider.promoteMember(groupId, userId),
            'Đã thăng $userName lên quản trị viên');
      case 'demote':
        report(await provider.demoteMember(groupId, userId),
            'Đã hạ $userName về thành viên');
      case 'kick':
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Xác nhận'),
            content: Text('Bạn có chắc muốn kick $userName khỏi nhóm?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.errorStrong),
                child: const Text('Kick'),
              ),
            ],
          ),
        );
        if (confirm == true) {
          report(await provider.kickMember(groupId, userId),
              'Đã mời $userName ra khỏi nhóm');
        }
    }
  }
}
