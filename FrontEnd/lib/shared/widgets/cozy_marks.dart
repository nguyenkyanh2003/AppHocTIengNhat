import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import 'line_icon.dart';
import 'pronounce.dart';

/// Các mảnh hiển thị nhỏ dùng khắp bản thiết kế Japanese Cozy: thẻ giấy, nhãn
/// mục, âm Hán Việt gạch chân cát, con dấu hanko, thanh tiến độ chia đoạn.

/// Thẻ giấy: nền thẻ, viền mảnh, bo 18–24.
class CozyPanel extends StatelessWidget {
  const CozyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.radius = 20,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? colors.border, width: borderWidth),
    );
    return Material(
      color: color ?? colors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Icon nằm trong ô vuông bo nền nhạt, đứng đầu dòng danh sách hay thẻ.
///
/// Không truyền [color] thì dùng sắc sage của app; truyền màu nhận diện (từ
/// vựng, kanji…) thì nền là màu đó pha nhạt, icon đi qua `readable` để vẫn đọc
/// được ở chế độ tối.
class IconSquare extends StatelessWidget {
  const IconSquare(this.icon, {super.key, this.color, this.size = 36});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent == null ? colors.tint : accent.withValues(alpha: colors.isDark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        icon,
        size: size * 0.55,
        color: accent == null ? colors.primaryStrong : colors.readable(accent),
      ),
    );
  }
}

/// Nhãn mục viết hoa nhỏ ("VÍ DỤ", "TỪ CHỨA CHỮ NÀY").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.size = 12});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        header: true,
        // Trình đọc màn hình đọc chữ gốc; chữ hoa chỉ là cách trình bày.
        label: text,
        excludeSemantics: true,
        child: Text(
          text.toUpperCase(),
          style: AppTypography.ui(
            size: size,
            weight: FontWeight.w800,
            color: context.colors.textSecondary,
            letterSpacing: 0.4,
          ),
        ),
      );
}

/// Âm Hán Việt viết hoa, gạch chân cát ấm — lợi thế riêng của người Việt nên
/// luôn được làm nổi, không nhét vào dòng chú thích mờ.
class HanVietTag extends StatelessWidget {
  const HanVietTag(this.text, {super.key, this.size = 13, this.underline = 3, this.flush = false});

  final String text;
  final double size;
  final double underline;

  /// Chữ sát mép trái, thẳng hàng với các dòng dưới nó trong thẻ canh trái.
  final bool flush;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Âm Hán Việt: $text',
        child: ExcludeSemantics(
          child: Container(
            padding: EdgeInsets.fromLTRB(flush ? 0 : size * 0.75, 2, size * 0.75, 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: context.colors.sand, width: underline)),
            ),
            child: Text(
              text.toUpperCase(),
              style: AppTypography.ui(
                size: size,
                weight: FontWeight.w900,
                color: context.colors.textPrimary,
                letterSpacing: size * 0.19,
              ),
            ),
          ),
        ),
      );
}

/// Viên nhãn nhỏ ("N5", "10 nét", "ước lượng N4").
class SoftPill extends StatelessWidget {
  const SoftPill(this.text, {super.key, this.outlined = false});

  final String text;

  /// Nền giấy có viền thay vì nền sương.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: outlined ? colors.surfaceVariant : colors.tint,
        borderRadius: AppRadius.pillAll,
        border: outlined ? Border.all(color: colors.border) : null,
      ),
      child: Text(
        text,
        style: AppTypography.ui(
            size: AppTypography.caption, weight: FontWeight.w800, color: colors.textPrimary),
      ),
    );
  }
}

/// Thanh tiến độ chia đoạn: đoạn đã qua sage, đoạn đang làm cát ấm, còn lại
/// màu kẻ.
class SegmentBar extends StatelessWidget {
  const SegmentBar({
    super.key,
    required this.total,
    required this.done,
    this.current,
    this.height = 8,
    this.gap = 3,
    this.semanticLabel,
  });

  final int total;
  final int done;

  /// Đoạn đang làm (chỉ số từ 0); `null` thì không tô đoạn nào màu cát.
  final int? current;
  final double height;
  final double gap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bar = Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            child: AnimatedContainer(
              duration: AppDurations.slow,
              height: height,
              decoration: BoxDecoration(
                color: i < done
                    ? AppColors.progress
                    : i == current
                        ? colors.sand
                        : colors.border,
                borderRadius: BorderRadius.circular(math.min(3, height / 2)),
              ),
            ),
          ),
        ],
      ],
    );
    if (semanticLabel == null) return ExcludeSemantics(child: bar);
    return Semantics(label: semanticLabel, child: ExcludeSemantics(child: bar));
  }
}

/// Thanh tiến độ liền (mục tiêu XP): nền giấy có viền, phần đầy là [fill].
class SoftProgressBar extends StatelessWidget {
  const SoftProgressBar({
    super.key,
    required this.value,
    this.fill,
    this.height = 8,
    this.semanticLabel,
  });

  final double value;
  final Color? fill;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: colors.surfaceVariant,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1)),
            duration: const Duration(milliseconds: 900),
            curve: const Cubic(.2, .7, .2, 1),
            builder: (context, v, _) => FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: BoxDecoration(color: fill ?? colors.sand, borderRadius: AppRadius.pillAll),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Con dấu hanko: một chữ Hán trong khung bo, nghiêng nhẹ như đóng tay.
///
/// [dashed] cho thứ chưa có (chuỗi ngày chưa bắt đầu, bài chưa học). [round]
/// vẽ khung tròn hơi méo như vòng mực của bài đã xong ở Lộ trình.
class HankoStamp extends StatelessWidget {
  const HankoStamp(
    this.char, {
    super.key,
    this.size = 32,
    this.color,
    this.textColor,
    this.dashed = false,
    this.round = false,
    this.angle = -5,
    this.borderWidth = 2,
    this.fontSize,
    this.fill,
  });

  final String char;
  final double size;
  final Color? color;
  final Color? textColor;
  final bool dashed;
  final bool round;

  /// Độ nghiêng, tính bằng độ.
  final double angle;
  final double borderWidth;
  final double? fontSize;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.colors.clay;
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: CustomPaint(
        painter: _StampPainter(color: ink, dashed: dashed, round: round, width: borderWidth, fill: fill),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Text(
              char,
              style: AppTypography.japaneseDisplay(
                size: fontSize ?? size * 0.56,
                weight: FontWeight.w700,
                color: textColor ?? ink,
              ).copyWith(height: 1.1),
            ),
          ),
        ),
      ),
    );
  }
}

class _StampPainter extends CustomPainter {
  _StampPainter({required this.color, required this.dashed, required this.round, required this.width, this.fill});

  final Color color;
  final bool dashed;
  final bool round;
  final double width;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final shape = round
        ? (Path()..addOval(rect))
        : (Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(size.width / 4))));
    if (fill != null) canvas.drawPath(shape, Paint()..color = fill!);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (!dashed) {
      canvas.drawPath(shape, paint);
      return;
    }
    for (final metric in shape.computeMetrics()) {
      const dash = 4.0;
      const space = 3.0;
      for (var d = 0.0; d < metric.length; d += dash + space) {
        canvas.drawPath(metric.extractPath(d, math.min(d + dash, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StampPainter old) =>
      old.color != color || old.dashed != dashed || old.round != round || old.fill != fill;
}

/// Khung viền nét đứt quanh [child] (ô chữ chưa học, ô ghi mẹo nhớ).
class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.child,
    this.color,
    this.radius = 12,
    this.width = 1.5,
  });

  final Widget child;
  final Color? color;
  final double radius;
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedRectPainter(color ?? context.colors.border, radius, width),
        child: child,
      );
}

class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter(this.color, this.radius, this.width);

  final Color color;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(width / 2), Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 5, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) => old.color != color || old.radius != radius;
}

/// Nút loa tròn: nền giấy, viền mảnh, icon sage. Đọc qua [pronounce].
class SpeakButton extends StatelessWidget {
  const SpeakButton({
    super.key,
    required this.text,
    this.audioUrl,
    this.size = 60,
    this.label,
    this.quiet = false,
    this.loud = false,
  });

  final String text;
  final String? audioUrl;
  final double size;
  final String? label;
  final bool quiet;
  final bool loud;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tooltip = label ?? 'Nghe phát âm $text';
    return Tooltip(
      message: tooltip,
      child: Semantics(
        container: true,
        button: true,
        label: tooltip,
        child: Material(
          color: colors.surfaceVariant,
          shape: CircleBorder(side: BorderSide(color: colors.border, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => pronounce(context, audioUrl: audioUrl, text: text, quiet: quiet),
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: LineIcon(
                  loud ? CozyIcon.speakerLoud : CozyIcon.speaker,
                  size: size * 0.42,
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gạch kéo nhỏ ở đầu tấm trượt.
class SheetGrip extends StatelessWidget {
  const SheetGrip({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(color: context.colors.border, borderRadius: AppRadius.pillAll),
        ),
      );
}

/// Đường kẻ ngang nét đứt, ngăn phần ví dụ với phần chính của thẻ.
class DashedRule extends StatelessWidget {
  const DashedRule({super.key, this.color, this.thickness = 1});

  final Color? color;
  final double thickness;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(double.infinity, thickness),
        painter: _DashedLinePainter(color ?? context.colors.border, thickness),
      );
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter(this.color, this.thickness);

  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness;
    const dash = 5.0;
    const gap = 4.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, size.height / 2), Offset((x + dash).clamp(0, size.width), size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color || old.thickness != thickness;
}
