import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../models/admin_user.dart';
import 'admin_user_actions_menu.dart';
import 'admin_user_status_badge.dart';
import 'admin_user_style.dart';

/// Cột của bảng người dùng trên vùng rộng.
///
/// Cùng dữ liệu với thẻ ở màn hẹp, chỉ khác cách bày: tên, email, vai trò,
/// trạng thái và cùng một menu thao tác.
List<AdaptiveColumn<AdminUser>> adminUserColumns() => [
      AdaptiveColumn(
        label: 'Người dùng',
        minWidth: 200,
        cell: (context, user) => Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: adminUserRoleColor(user),
              child: Text(
                adminUserInitial(user),
                style: AppTypography.ui(size: AppTypography.caption, color: Colors.white),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                user.displayName.isEmpty ? 'Chưa đặt tên' : user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      AdaptiveColumn(
        label: 'Email',
        minWidth: 220,
        cell: (context, user) => Text(user.email, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      AdaptiveColumn(
        label: 'Vai trò',
        width: 120,
        cell: (context, user) => Text(user.isAdmin ? 'Quản trị viên' : 'Người học'),
      ),
      AdaptiveColumn(
        label: 'Trạng thái',
        width: 120,
        cell: (context, user) => Align(
          alignment: Alignment.centerLeft,
          child: AdminUserStatusBadge(status: user.status),
        ),
      ),
      AdaptiveColumn(
        label: 'Thao tác',
        width: 72,
        alignEnd: true,
        cell: (context, user) => AdminUserActionsMenu(user: user),
      ),
    ];
