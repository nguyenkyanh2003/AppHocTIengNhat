import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import 'cozy_controls.dart';
import 'cozy_marks.dart';
import 'line_icon.dart';
import 'count_up_text.dart';
import 'yuzu_mascot.dart';

/// Khoảnh khắc "xong rồi" của bản thiết kế Japanese Cozy: ba vầng cát lan ra
/// sau lưng Yuzu, rồi một con dấu đất nung đóng xuống góc.
///
/// Một chuyển động duy nhất, dịu, chạy một lần — đỉnh của buổi học nên đáng
/// nhớ nhưng không ồn ào. Tắt hiệu ứng thì mọi thứ ở sẵn vị trí cuối.
class DoneHero extends StatelessWidget {
  const DoneHero({
    super.key,
    this.stamp,
    this.pose = YuzuPose.sit,
    this.semanticLabel = 'Mèo Yuzu chúc mừng bạn',
    this.height = 280,
  });

  /// Chữ Hán trên con dấu (chữ đại diện của bài); `null` thì không đóng dấu.
  final String? stamp;
  final YuzuPose pose;
  final String semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glow = dark ? 0.6 : 1.0;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final scale = height / 300;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 1400),
      builder: (context, t, _) {
        double phase(double start, double end, Curve curve) =>
            curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
        Widget ring(double size, double opacity, double start, double end) {
          final p = phase(start, end, Curves.easeOutCubic);
          return Transform.scale(
            scale: 0.6 + 0.4 * p,
            child: Container(
              width: size * scale,
              height: size * scale,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.sand.withValues(alpha: opacity * glow * p),
              ),
            ),
          );
        }

        final stampIn = phase(0.64, 0.92, Curves.easeOutBack);
        return SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ring(300, 0.16, 0, 1),
              ring(232, 0.22, 0.09, 0.86),
              ring(168, 0.34, 0.17, 0.81),
              Padding(
                padding: EdgeInsets.only(top: 10 * scale),
                child: YuzuMascot(pose: pose, size: 180 * scale, semanticLabel: semanticLabel),
              ),
              if (stamp != null)
                Align(
                  alignment: const Alignment(0.62, 0.72),
                  child: Opacity(
                    opacity: phase(0.64, 0.78, Curves.linear),
                    child: Transform.scale(
                      scale: 1.5 - 0.5 * stampIn,
                      child: ExcludeSemantics(
                        child: HankoStamp(
                          stamp!,
                          size: 64 * scale,
                          borderWidth: 3,
                          angle: -9,
                          fill: colors.background,
                          fontSize: 36 * scale,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Nhãn nhỏ, câu chúc và số XP chạy từ 0 lên.
class DoneHeadline extends StatelessWidget {
  const DoneHeadline({super.key, this.kicker, required this.title, this.xp});

  final String? kicker;
  final String title;

  /// XP vừa nhận; `null` khi chưa đọc được số dư mới.
  final int? xp;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        if (kicker != null)
          Text(kicker!.toUpperCase(),
              textAlign: TextAlign.center,
              style:
                  AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.textSecondary, letterSpacing: 0.3)),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(title,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: 28, weight: FontWeight.w800, color: colors.textPrimary, height: 1.2)),
        ),
        if (xp != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              CountUpText(
                value: xp!,
                prefix: '+',
                style: AppTypography.ui(size: 44, weight: FontWeight.w900, color: colors.textPrimary, height: 1.15),
              ),
              const SizedBox(width: 6),
              Text('XP', style: AppTypography.ui(size: 20, weight: FontWeight.w800, color: colors.textSecondary)),
            ],
          ),
        ],
      ],
    );
  }
}

/// Một ô số liệu của màn xong: số đậm, nhãn nhỏ.
class DoneStat {
  const DoneStat(this.value, this.label, {this.mark});

  final String value;
  final String label;

  /// Chữ Hán nhỏ màu đất nung trước số (続 của chuỗi ngày).
  final String? mark;
}

/// Hàng ô số liệu cao bằng nhau, chia đều bề ngang.
class DoneStatRow extends StatelessWidget {
  const DoneStatRow({super.key, required this.stats});

  final List<DoneStat> stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, stat) in stats.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: CozyPanel(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        if (stat.mark != null)
                          TextSpan(
                            text: '${stat.mark} ',
                            style: AppTypography.japaneseDisplay(
                                size: 16, weight: FontWeight.w700, color: colors.readable(colors.clay)),
                          ),
                        TextSpan(text: stat.value),
                      ]),
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(size: 20, weight: FontWeight.w900, color: colors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(stat.label,
                        textAlign: TextAlign.center,
                        style: AppTypography.ui(
                            size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Một câu nói thêm dưới con số ở màn xong phiên ("Đã thuộc cả hàng あ.").
class DoneNote extends StatelessWidget {
  const DoneNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.ui(size: 15, color: context.colors.textSecondary, height: 1.5),
      ),
    );
  }
}

/// Hai lối đi tiếp ở cuối màn xong phiên: nút chính sage, nút phụ viền mảnh.
class DoneActions extends StatelessWidget {
  const DoneActions({
    super.key,
    required this.primary,
    required this.onPrimary,
    this.primaryIcon,
    this.secondary,
    this.onSecondary,
  });

  final String primary;
  final VoidCallback onPrimary;
  final LineIconData? primaryIcon;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CozyPrimaryButton(label: primary, leadingIcon: primaryIcon, height: 56, onPressed: onPrimary),
        if (secondary != null) ...[
          const SizedBox(height: 10),
          CozyOutlineButton(label: secondary!, height: 52, onPressed: onSecondary),
        ],
      ],
    );
  }
}
