import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/calm_colors.dart';

/// Một ô trên trang hub: biểu tượng trong khung màu, tiêu đề và mô tả ngắn.
///
/// Dùng chung cho mục điều hướng lẫn ô hành động (Đăng xuất), để hai loại ô
/// luôn cùng kích thước và cùng cách co chữ.
class HubTile extends StatelessWidget {
  const HubTile({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.subtitle,
    this.labelColor,
    this.trailing,
  });

  final String label;
  final String? subtitle;
  final IconData icon;

  /// Màu của biểu tượng và nền nhạt quanh nó.
  final Color color;

  /// Màu tiêu đề; để trống thì theo theme. Ô hành động nguy hiểm dùng màu lỗi.
  final Color? labelColor;

  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.card,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, color: context.colors.readable(color)),
              ),
              AppGap.md,
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // `Flexible` để khi người dùng phóng to cỡ chữ hệ thống,
                    // khối chữ bớt dòng thay vì đội cao hơn ô thẻ và tràn.
                    Flexible(
                      child: Text(
                        label,
                        style: theme.textTheme.titleMedium?.copyWith(
                            color: labelColor == null
                                ? null
                                : context.colors.readable(labelColor!)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (subtitle != null)
                      Flexible(
                        child: Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                AppGap.sm,
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Lối đi chính của một trang hub: một thẻ rộng cả hàng, nền sương như khối
/// "Bài học tiếp theo" ở Trang chủ.
///
/// Trước đây mọi ô của hub cùng cỡ, nên "Bài học" — đường chính của khoá — có
/// cùng trọng lượng thị giác với "Tìm kiếm". Một thẻ to hơn hẳn trả lời được
/// câu "vào đây thì bấm gì" mà không cần đọc hết trang.
class HubFeatureTile extends StatelessWidget {
  const HubFeatureTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  final String label;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Widget? trailing;

  static const double _iconBox = 56;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: calm.hero,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: _iconBox,
                height: _iconBox,
                decoration: BoxDecoration(
                  color: calm.card,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, size: 28, color: calm.accent),
              ),
              AppGap.lg,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label,
                        style:
                            textTheme.titleLarge?.copyWith(color: calm.onHero)),
                    if (subtitle != null) ...[
                      AppGap.xs,
                      Text(subtitle!,
                          style: textTheme.bodySmall
                              ?.copyWith(color: calm.onHeroMuted)),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[AppGap.sm, trailing!],
              AppGap.sm,
              Icon(Icons.arrow_forward, color: calm.accent),
            ],
          ),
        ),
      ),
    );
  }
}
