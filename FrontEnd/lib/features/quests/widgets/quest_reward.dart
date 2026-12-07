import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../models/daily_quests.dart';

/// Dòng phần thưởng ở chân thẻ nhiệm vụ: lời hứa khi chưa xong, nút nhận khi
/// xong cả ba, con dấu "済" khi đã nhận.
class QuestReward extends StatelessWidget {
  const QuestReward({
    super.key,
    required this.quests,
    required this.claiming,
    required this.justClaimed,
    required this.onClaim,
  });

  final DailyQuests quests;
  final bool claiming;
  final bool justClaimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final caption = AppTypography.ui(size: 14, weight: FontWeight.w600, color: calm.textSecondary);
    final reward = '+${quests.rewardXp} XP';

    if (quests.claimed) {
      return Row(
        children: [
          QuestStamp(animate: justClaimed),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text('Đã nhận $reward hôm nay. Mai có nhiệm vụ mới nhé!',
                style: caption.copyWith(color: calm.textPrimary)),
          ),
        ],
      );
    }

    if (quests.canClaim) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: claiming ? null : onClaim,
          style: FilledButton.styleFrom(
            backgroundColor: calm.green,
            foregroundColor: calm.onGreen,
            minimumSize: const Size.fromHeight(48),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonAll),
            textStyle: AppTypography.ui(size: 16, weight: FontWeight.w700),
          ),
          icon: claiming
              ? SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: calm.onGreen),
                )
              : const Icon(Icons.redeem_rounded),
          label: Text('Nhận $reward'),
        ),
      );
    }

    return Row(
      children: [
        Icon(Icons.redeem_outlined, size: 20, color: calm.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text('Xong cả ba nhiệm vụ để nhận $reward', style: caption)),
      ],
    );
  }
}

/// Con dấu hanko "済" (đã xong) màu đất nung, hơi nghiêng như đóng tay.
///
/// [animate]: vừa nhận thưởng trong phiên này thì con dấu "đóng" xuống một lần
/// — to rồi thu về, không lặp, bỏ qua khi máy bật giảm chuyển động.
class QuestStamp extends StatelessWidget {
  const QuestStamp({super.key, this.animate = false});

  final bool animate;

  static const double _size = 48;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final ink = calm.today;
    final stamp = Transform.rotate(
      angle: -8 * math.pi / 180,
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ink.withValues(alpha: 0.08),
          border: Border.all(color: ink, width: 2.5),
        ),
        child: Text('済', style: AppTypography.japaneseDisplay(size: 22, weight: FontWeight.w700, color: ink)),
      ),
    );

    final still = !animate || MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: 'Đã nhận thưởng',
      excludeSemantics: true,
      child: still
          ? stamp
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: AppDurations.slow,
              curve: Curves.easeOutBack,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0, 1).toDouble(),
                child: Transform.scale(scale: 1.6 - 0.6 * t, child: child),
              ),
              child: stamp,
            ),
    );
  }
}
