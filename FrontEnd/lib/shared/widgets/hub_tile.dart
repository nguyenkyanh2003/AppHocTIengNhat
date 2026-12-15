import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import 'cozy_marks.dart';
import 'line_icon.dart';

/// Biểu tượng của một mục: icon nét mảnh của bản thiết kế nếu có, không thì
/// icon Material.
Widget _glyph(IconData icon, LineIconData? line, {required Color color, required double size}) =>
    line == null ? Icon(icon, size: size, color: color) : LineIcon(line, size: size, strokeWidth: 2, color: color);

/// Một ô trên trang hub (bản thiết kế Japanese Cozy): khung icon màu nhận diện,
/// tên đậm, mô tả ngắn, trên thẻ giấy bo 18.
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
    this.lineIcon,
  });

  final String label;
  final String? subtitle;
  final IconData icon;
  final LineIconData? lineIcon;

  /// Màu nền khung icon.
  final Color color;

  /// Màu tiêu đề; để trống thì theo theme. Ô hành động nguy hiểm dùng màu lỗi.
  final Color? labelColor;

  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(11)),
                // Icon kem trên nền màu nhận diện như bản thiết kế; tên mục ngay dưới
                // mang nghĩa, icon chỉ để nhận ra nhanh.
                child: _glyph(icon, lineIcon, color: AppColors.onIdentity, size: 19),
              ),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.ui(
              size: AppTypography.body,
              weight: FontWeight.w800,
              color: labelColor == null ? colors.textPrimary : colors.readable(labelColor!),
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.ui(
                  size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary, height: 1.35),
            ),
        ],
      ),
    );
  }
}

/// Một dòng trong nhóm dạng danh sách của trang hub.
class HubListRow extends StatelessWidget {
  const HubListRow({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.lineIcon,
    this.color,
    this.labelColor,
    this.trailing,
    this.divider = true,
  });

  final String label;
  final String? subtitle;
  final IconData icon;
  final LineIconData? lineIcon;

  /// Nền khung icon; `null` là nền giấy trung tính.
  final Color? color;
  final Color? labelColor;
  final VoidCallback onTap;
  final Widget? trailing;

  /// Đường kẻ phía trên (mọi dòng trừ dòng đầu).
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = color ?? colors.surfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: divider ? colors.border : Colors.transparent)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(10)),
              child: _glyph(icon, lineIcon,
                  color: color == null ? colors.textPrimary : AppColors.onFill(fill), size: 18),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: AppTypography.ui(
                          size: 15,
                          weight: FontWeight.w800,
                          color: labelColor == null ? colors.textPrimary : colors.readable(labelColor!))),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: AppTypography.ui(
                            size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary)),
                ],
              ),
            ),
            if (trailing != null) ...[AppGap.sm, trailing!],
            const SizedBox(width: AppSpacing.xs),
            LineIcon(CozyIcon.chevronRight, size: 18, strokeWidth: 2, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Lối đi chính của một trang hub: thẻ sage rộng cả hàng, một chữ Hán lớn mờ ở
/// góc, nhãn nhỏ, tiêu đề, thanh tiến độ (nếu có) và nút viên "Xem lộ trình →".
///
/// Một thẻ to hơn hẳn trả lời được câu "vào đây thì bấm gì" mà không cần đọc
/// hết trang.
class HubFeatureTile extends StatelessWidget {
  const HubFeatureTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.kicker,
    this.emblem,
    this.progress,
    this.cta = 'Mở',
  });

  /// Tiêu đề lớn; có thể xuống dòng.
  final String label;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Widget? trailing;

  /// Dòng nhãn viết hoa phía trên tiêu đề ("LỘ TRÌNH N5 · 6/12 BÀI").
  final String? kicker;

  /// Chữ Hán trang trí mờ ở góc phải.
  final String? emblem;

  /// (đã xong, tổng) — vẽ thanh chia đoạn.
  final (int, int)? progress;
  final String cta;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = colors.onAction;
    return Semantics(
      button: true,
      label: [kicker, label.replaceAll('\n', ' '), subtitle].whereType<String>().join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.action,
        borderRadius: AppRadius.xlAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              if (emblem != null)
                Positioned(
                  right: -6,
                  top: -14,
                  child: Text(emblem!,
                      style: AppTypography.japaneseDisplay(
                              size: 140, weight: FontWeight.w900, color: ink.withValues(alpha: 0.12))
                          .copyWith(height: 1)),
                ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kicker != null) ...[
                      Text(kicker!.toUpperCase(),
                          style: AppTypography.ui(
                              size: AppTypography.caption,
                              weight: FontWeight.w800,
                              color: ink.withValues(alpha: 0.9),
                              letterSpacing: 0.5)),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(label,
                              style: AppTypography.ui(size: 22, weight: FontWeight.w800, color: ink, height: 1.27)),
                        ),
                        if (trailing != null) trailing!,
                      ],
                    ),
                    if (subtitle != null && kicker == null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(subtitle!,
                          style: AppTypography.ui(
                              size: AppTypography.bodySmall, color: ink.withValues(alpha: 0.85), height: 1.4)),
                    ],
                    if (progress case (final done, final total) when total > 0) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < total; i++) ...[
                            if (i > 0) const SizedBox(width: 3),
                            Expanded(
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: ink.withValues(alpha: i < done ? 1 : i == done ? 0.6 : 0.25),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(cta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.action)),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          LineIcon(CozyIcon.arrowRight, size: 18, strokeWidth: 2, color: colors.action),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
