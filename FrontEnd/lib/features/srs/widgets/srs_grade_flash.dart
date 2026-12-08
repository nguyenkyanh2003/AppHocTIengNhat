import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';

/// Xác nhận một lượt vừa được ghi: "Nhớ" hay "Chưa nhớ" hiện lên rồi tan đi.
///
/// Trước đây bấm xong thì thẻ mới hiện ra mà không có gì nói lượt vừa rồi đã
/// được nhận — người học không biết mình vừa bấm đúng nút chưa. Nhãn này nổi
/// lên nửa giây rồi tắt: đủ để thấy, không chặn thẻ tiếp theo.
///
/// [token] đổi mỗi lần chấm; đó là thứ khởi động lại chuyển động. `token == 0`
/// nghĩa là chưa chấm thẻ nào nên không vẽ gì.
class SrsGradeFlash extends StatelessWidget {
  const SrsGradeFlash({
    super.key,
    required this.token,
    required this.remembered,
  });

  final int token;
  final bool remembered;

  /// Quãng đường nhãn trôi lên trong lúc tan.
  static const double _rise = 14;

  @override
  Widget build(BuildContext context) {
    if (token == 0) return const SizedBox.shrink();

    final calm = CalmColors.of(context);
    final tint = remembered
        ? context.colors.readable(AppColors.success)
        : context.colors.error;
    final label = remembered ? 'Nhớ' : 'Chưa nhớ';

    final chip = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: calm.card,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: tint),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(remembered ? Icons.check : Icons.refresh, size: 18, color: tint),
          AppGap.xs,
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: tint),
            ),
          ),
        ],
      ),
    );

    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        label: 'Đã ghi: $label',
        excludeSemantics: true,
        // Tắt chuyển động thì nhãn đứng yên cho tới lượt sau, chứ không biến
        // mất: người đã tắt chuyển động vẫn cần biết lượt vừa rồi được ghi.
        child: MediaQuery.of(context).disableAnimations
            ? chip
            : TweenAnimationBuilder<double>(
                // Khoá theo lượt chấm: mỗi lượt là một chuyển động mới từ đầu.
                key: ValueKey(token),
                tween: Tween(begin: 0, end: 1),
                duration: AppDurations.slow,
                curve: Curves.easeOut,
                builder: (context, value, child) => Opacity(
                  // Lên rồi xuống trong một lần chạy, không cần controller riêng.
                  opacity: math.sin(value * math.pi),
                  child: Transform.translate(
                    offset: Offset(0, -_rise * value),
                    child: child,
                  ),
                ),
                child: chip,
              ),
      ),
    );
  }
}
