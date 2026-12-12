import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/models/user.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';

/// Một nhóm cài đặt: nhãn mục nhỏ, các dòng nằm chung một tấm giấy và cách
/// nhau bằng đường kẻ mảnh.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
            child: SectionLabel(title),
          ),
          CozyPanel(
            radius: 18,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0) Divider(height: 1, indent: 64, color: context.colors.border),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dòng tên người dùng.
class SettingsUserInfoTile extends StatelessWidget {
  const SettingsUserInfoTile({
    super.key,
    required this.user,
  });

  final User? user;

  @override
  Widget build(BuildContext context) {
    final user = this.user;
    final colors = context.colors;
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: colors.tint,
        foregroundColor: colors.primaryStrong,
        backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
        child: user?.avatar == null ? const Icon(Icons.person_outline, size: 20) : null,
      ),
      title: Text(user?.fullName ?? 'Người dùng'),
      subtitle: Text(user?.email ?? ''),
    );
  }
}

/// Một dòng dẫn sang màn khác.
class SettingsMenuTile extends StatelessWidget {
  const SettingsMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  /// Tóm tắt lựa chọn hiện tại của trang con, nếu có.
  final String? subtitle;

  /// Thao tác không hoàn tác được (xoá tài khoản): chữ và icon màu lỗi, không
  /// có mũi tên vì nó mở hộp xác nhận chứ không sang màn khác.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final danger = colors.readable(AppColors.error);
    return ListTile(
      leading: IconSquare(icon, color: destructive ? AppColors.error : null),
      title: Text(title),
      textColor: destructive ? danger : null,
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: destructive ? null : LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
      onTap: onTap,
    );
  }
}

/// Dòng có hộp chọn bên phải (ngôn ngữ, giao diện).
class SettingsDropdownTile<T> extends StatelessWidget {
  const SettingsDropdownTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListTile(
      leading: IconSquare(icon),
      title: Text(title),
      trailing: DropdownButton<T>(
        value: value,
        items: items,
        onChanged: onChanged,
        underline: const SizedBox.shrink(),
        borderRadius: AppRadius.mdAll,
        dropdownColor: colors.surface,
        icon: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xs),
          child: Icon(Icons.expand_more, size: 20, color: colors.textSecondary),
        ),
        style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textPrimary),
      ),
    );
  }
}
