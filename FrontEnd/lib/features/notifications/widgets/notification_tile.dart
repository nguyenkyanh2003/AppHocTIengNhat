import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/notification.dart';

/// Một thông báo trong danh sách: chưa đọc thì nền nhấn và tiêu đề đậm. Nút
/// xoá có ở mọi thông báo, đã đọc hay chưa.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.busy,
    required this.onOpen,
    required this.onDelete,
  });

  final AppNotification notification;

  /// Đang đọc/xoá thông báo này — tắt nút xoá để không gửi hai lần.
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final textTheme = Theme.of(context).textTheme;
    final type = notification.type;
    final badgeIcon = notification.badgeIcon;

    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: CozyPanel(
        radius: 18,
        padding: EdgeInsets.zero,
        // Chưa đọc: nền sương và viền sage, như mẩu giấy mới kẹp vào sổ.
        color: unread ? colors.tint : null,
        borderColor: unread ? colors.primary.withValues(alpha: 0.35) : null,
        child: ListTile(
          key: ValueKey('notification-${notification.id}'),
          onTap: onOpen,
          leading: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color.alphaBlend(type.color.withValues(alpha: 0.15), colors.surface),
              borderRadius: BorderRadius.circular(12),
            ),
            // Thông báo huy hiệu hiện đúng biểu tượng của huy hiệu đó.
            child: badgeIcon != null
                ? ExcludeSemantics(child: Text(badgeIcon, style: const TextStyle(fontSize: AppTypography.title)))
                : Icon(type.icon, color: colors.readable(type.color), size: 20),
          ),
          title: Text(
            notification.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: unread ? FontWeight.w800 : FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.xs),
              Text(notification.message, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${type.label} · ${timeAgo(notification.createdAt, DateTime.now())}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
          trailing: IconButton(
            tooltip: 'Xoá thông báo',
            icon: Icon(Icons.delete_outline, color: colors.textSecondary),
            onPressed: busy ? null : onDelete,
          ),
        ),
      ),
    );
  }
}

/// Bộ lọc Tất cả / Chưa đọc / Đã đọc; chip "Chưa đọc" kèm số đếm khi có.
class NotificationFilterBar extends StatelessWidget {
  const NotificationFilterBar({
    super.key,
    required this.selected,
    required this.unreadCount,
    required this.onSelected,
  });

  final NotificationFilter selected;
  final int unreadCount;
  final ValueChanged<NotificationFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return CozySegmentTabs<NotificationFilter>(
      expand: true,
      semanticLabel: 'Lọc thông báo',
      options: [
        for (final filter in NotificationFilter.values)
          (
            filter,
            filter == NotificationFilter.unread && unreadCount > 0 ? '${filter.label} ($unreadCount)' : filter.label,
          ),
      ],
      selected: selected,
      onChanged: onSelected,
    );
  }
}

/// "Vừa xong", "5 phút trước"... quá một tuần thì hiện ngày theo giờ máy.
String timeAgo(DateTime time, DateTime now) {
  final difference = now.difference(time);
  if (difference.inMinutes < 1) return 'Vừa xong';
  if (difference.inHours < 1) return '${difference.inMinutes} phút trước';
  if (difference.inDays < 1) return '${difference.inHours} giờ trước';
  if (difference.inDays < 7) return '${difference.inDays} ngày trước';
  final local = time.toLocal();
  return '${local.day}/${local.month}/${local.year}';
}

extension on NotificationType {
  IconData get icon => switch (this) {
        NotificationType.system => Icons.campaign_outlined,
        NotificationType.lesson => Icons.menu_book,
        NotificationType.exam => Icons.assignment_outlined,
        NotificationType.achievement => Icons.emoji_events_outlined,
      };

  Color get color => switch (this) {
        NotificationType.system => AppColors.info,
        NotificationType.lesson => AppColors.lesson,
        NotificationType.exam => AppColors.jlpt,
        NotificationType.achievement => AppColors.accent,
      };
}
