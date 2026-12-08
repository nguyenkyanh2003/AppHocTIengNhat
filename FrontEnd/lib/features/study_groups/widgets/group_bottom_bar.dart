import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/study_group_provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/study_group.dart';

/// Nút tham gia, rời hoặc xoá nhóm ở cuối màn.
class GroupBottomBar extends StatelessWidget {
  const GroupBottomBar({
    super.key,
    required this.group,
    required this.isMember,
    required this.isCreator,
    required this.currentUserId,
  });

  final StudyGroup group;
  final bool isMember;
  final bool isCreator;
  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Widget button;
    if (isMember) {
      button = isCreator
          ? CozyOutlineButton(
              label: 'Xóa nhóm',
              foreground: colors.error,
              onPressed: () => _confirmDeleteGroup(context, group.id),
            )
          : CozyOutlineButton(
              label: 'Rời nhóm',
              foreground: colors.error,
              onPressed: () => _confirmLeaveGroup(context, group.id),
            );
    } else if (group.isFull()) {
      button = const CozyPrimaryButton(label: 'Nhóm đã đầy', onPressed: null, height: 50, fontSize: AppTypography.body);
    } else {
      button = CozyPrimaryButton(
        label: 'Tham gia nhóm',
        leadingIcon: CozyIcon.plus,
        height: 50,
        fontSize: AppTypography.body,
        onPressed: () => _joinGroup(context, group.id),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(top: false, child: SizedBox(width: double.infinity, child: button)),
    );
  }

  Future<void> _joinGroup(BuildContext context, String groupId) async {
    final messenger = ScaffoldMessenger.of(context);
    _report(messenger, await context.read<StudyGroupProvider>().joinGroup(groupId), 'Đã tham gia nhóm thành công!');
  }

  void _confirmLeaveGroup(BuildContext context, String groupId) async {
    final hostContext = context;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận rời nhóm'),
        content: const Text('Bạn có chắc muốn rời khỏi nhóm này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorStrong),
            child: const Text('Rời nhóm'),
          ),
        ],
      ),
    );

    if (!hostContext.mounted || confirm != true) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<StudyGroupProvider>().leaveGroup(groupId);
    _report(messenger, error, 'Đã rời nhóm');
    if (error == null) navigator.pop();
  }

  void _confirmDeleteGroup(BuildContext context, String groupId) async {
    final hostContext = context;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa nhóm'),
        content: const Text(
          'Bạn có chắc muốn xóa nhóm này? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorStrong),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (!hostContext.mounted || confirm != true) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<StudyGroupProvider>().deleteGroup(groupId);
    _report(messenger, error, 'Đã xóa nhóm');
    if (error == null) navigator.pop();
  }
}

/// Báo kết quả một thao tác: [error] `null` là xong.
void _report(ScaffoldMessengerState messenger, String? error, String done) =>
    messenger.showSnackBar(SnackBar(content: Text(error ?? done)));

