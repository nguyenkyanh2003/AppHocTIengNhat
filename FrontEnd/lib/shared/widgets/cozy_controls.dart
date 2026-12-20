import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import 'line_icon.dart';
import 'up_navigation.dart';

/// Các nút và thanh đầu trang của bản thiết kế Japanese Cozy.
///
/// Màn trong luồng học không dùng `AppBar` Material: đầu trang là một hàng mảnh
/// gồm nút quay lại 44 × 44, tiêu đề đậm 16px và vài nút phụ, liền với nền
/// giấy kem. Nút chính cao 54–56, bo 16, chữ 17 đậm.

/// Nút icon vuông 44 × 44 (đủ vùng chạm), bo 12, không nền.
class CozyIconButton extends StatelessWidget {
  const CozyIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.iconSize = 24,
    this.strokeWidth = 2,
  });

  final LineIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final double iconSize;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          container: true,
          button: true,
          label: tooltip,
          child: InkWell(
            onTap: onPressed,
            borderRadius: AppRadius.mdAll,
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: LineIcon(icon,
                    size: iconSize,
                    strokeWidth: strokeWidth,
                    color: color ?? context.colors.textPrimary),
              ),
            ),
          ),
        ),
      );
}

/// Hàng đầu trang: nút quay lại (hoặc đóng), tiêu đề, các nút phụ bên phải.
///
/// [onLeading] mặc định là quay lại màn trước.
class CozyTopBar extends StatelessWidget {
  const CozyTopBar({
    super.key,
    this.title,
    this.leading = CozyIcon.back,
    this.leadingTooltip = 'Quay lại',
    this.onLeading,
    this.middle,
    this.trailing = const [],
    this.padding = const EdgeInsets.fromLTRB(10, 12, 12, 0),
  });

  final String? title;
  final LineIconData leading;
  final String leadingTooltip;
  final VoidCallback? onLeading;

  /// Thay cho [title] khi giữa hàng là thanh tiến độ hay bộ chọn.
  final Widget? middle;
  final List<Widget> trailing;
  final EdgeInsets padding;

  /// Có trang để quay về thì pop (vẫn qua `PopScope` của màn). Mở thẳng bằng
  /// link hay F5 thì không có gì để pop: về trang cha thay vì đứng im.
  static void _leave(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.maybePop();
      return;
    }
    final parent = UpNavigation.parentOfCurrent(context);
    if (parent != null) context.go(parent);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isClose = leading == CozyIcon.close;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          CozyIconButton(
            icon: leading,
            tooltip: leadingTooltip,
            color: isClose ? colors.textSecondary : colors.textPrimary,
            iconSize: isClose ? 22 : 24,
            onPressed: onLeading ?? () => _leave(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (middle != null)
            Expanded(child: middle!)
          else
            Expanded(
              child: Text(
                title ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                    size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
              ),
            ),
          ...trailing,
        ],
      ),
    );
  }
}

/// Nút hành động chính: nền sage, chữ 17 đậm, bo 16.
class CozyPrimaryButton extends StatelessWidget {
  const CozyPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.height = 54,
    this.fontSize = 17,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final LineIconData? leadingIcon;
  final LineIconData? trailingIcon;
  final double height;
  final double fontSize;

  /// Đang chờ máy chủ: hiện vòng xoay, khoá nút.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null && !busy;
    final foreground = colors.onAction;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? colors.action : colors.action.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy)
                    SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: foreground),
                    )
                  else ...[
                    if (leadingIcon != null) ...[
                      LineIcon(leadingIcon!, size: 18, strokeWidth: 2, color: foreground),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTypography.ui(size: fontSize, weight: FontWeight.w800, color: foreground),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 10),
                      LineIcon(trailingIcon!, size: 20, strokeWidth: 2, color: foreground),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút phụ: viền mảnh 1,5px màu kẻ, chữ mực.
class CozyOutlineButton extends StatelessWidget {
  const CozyOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.leading,
    this.height = 52,
    this.fontSize = 15,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final LineIconData? leadingIcon;

  /// Hình có màu riêng (logo), thay cho [leadingIcon] vẽ theo màu chữ.
  final Widget? leading;
  final double height;
  final double fontSize;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = foreground ?? colors.textPrimary;
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.border, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading case final leading?) ...[
                    leading,
                    const SizedBox(width: AppSpacing.sm),
                  ] else if (leadingIcon != null) ...[
                    LineIcon(leadingIcon!, size: 18, color: color),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                          size: fontSize,
                          weight: FontWeight.w800,
                          color: onPressed == null ? colors.textDisabled : color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Liên kết phụ gạch chân nhẹ ("Bỏ qua ôn, vào thẳng Bài 7").
class CozyTextLink extends StatelessWidget {
  const CozyTextLink({super.key, required this.label, required this.onPressed, this.color});

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadius.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Center(
              widthFactor: 1,
              // Vạch là viền dưới chứ không phải `TextDecoration.underline`: gạch
              // chân của chữ vẽ đè lên dấu nặng và đuôi g, p, y, chữ trông như bị cắt.
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.border, width: 2))),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTypography.ui(
                    size: AppTypography.bodySmall,
                    weight: FontWeight.w700,
                    color: color ?? colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bộ chọn dạng viên ("Luyện | Thi", "Hiragana | Katakana").
class CozySegmentTabs<T> extends StatelessWidget {
  const CozySegmentTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
    this.expand = false,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final String? semanticLabel;

  /// Trải đều các ô trên cả bề ngang (bộ chọn cấp N5–N1); chữ co lại khi
  /// phóng to thay vì tràn.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colors.surfaceVariant,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final (value, label) in options)
              if (expand)
                Expanded(
                  child: _SegmentTab(
                    label: label,
                    selected: value == selected,
                    fit: true,
                    onTap: onChanged == null ? null : () => onChanged!(value),
                  ),
                )
              else
                _SegmentTab(
                  label: label,
                  selected: value == selected,
                  onTap: onChanged == null ? null : () => onChanged!(value),
                ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({required this.label, required this.selected, required this.onTap, this.fit = false});

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool fit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Text(
      label,
      style: AppTypography.ui(
        size: 13,
        weight: selected ? FontWeight.w800 : FontWeight.w700,
        color: selected ? colors.textPrimary : colors.textSecondary,
      ),
    );
    return Semantics(
      container: true,
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: fit ? 4 : 13),
              child: Center(
                widthFactor: 1,
                child: fit ? FittedBox(fit: BoxFit.scaleDown, child: text) : text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút icon vuông có viền (56 × 56) đứng cạnh nút chính ở chân màn học:
/// lùi lại, đánh dấu, thẻ trước/sau.
class CozySquareButton extends StatelessWidget {
  const CozySquareButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 56,
    this.color,
  });

  final LineIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  /// Màu icon; mặc định mực phụ. Nút "nghe" dùng sage để mời bấm.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        container: true,
        button: true,
        enabled: enabled,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: LineIcon(icon,
                    size: 22,
                    strokeWidth: 1.8,
                    color: enabled
                        ? (color ?? colors.textSecondary)
                        : (color ?? colors.textSecondary).withValues(alpha: 0.4)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
