import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/payment_plan.dart';

/// Chữ đóng dấu của từng gói: sơ (bắt đầu), thượng, cực.
const _planMarks = {'basic': '初', 'pro': '上', 'premium': '極'};

/// Một gói dịch vụ để chọn.
class PaymentPlanCard extends StatelessWidget {
  const PaymentPlanCard({
    super.key,
    required this.plan,
    required this.isSelected,
    required this.selectPlan,
  });

  final PaymentPlan plan;
  final bool isSelected;
  final void Function(String planId) selectPlan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        selected: isSelected,
        child: CozyPanel(
          onTap: () => selectPlan(plan.id),
          radius: 22,
          color: isSelected ? colors.tint : null,
          borderColor: isSelected ? colors.primary : null,
          borderWidth: isSelected ? 2 : 1,
          padding: const EdgeInsets.all(AppSpacing.lg + 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MediaQuery.withNoTextScaling(
                    child: HankoStamp(
                      _planMarks[plan.id] ?? plan.icon,
                      size: 44,
                      color: isSelected ? colors.primary : colors.clay,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              plan.name,
                              style: AppTypography.ui(
                                  size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary),
                            ),
                            if (plan.recommended) const SoftPill('Được khuyến nghị'),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          plan.price,
                          style: AppTypography.heroDisplay(size: AppTypography.title, color: colors.primaryStrong),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _SelectDot(selected: isSelected),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              for (final feature in plan.features)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: LineIcon(CozyIcon.check, size: 16, strokeWidth: 2.4, color: colors.primary),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Text(
                          feature,
                          style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.4),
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

/// Chấm chọn ở góc thẻ: vòng rỗng, chọn rồi thì tô sage kèm dấu tích.
class _SelectDot extends StatelessWidget {
  const _SelectDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? colors.action : Colors.transparent,
        border: Border.all(color: selected ? colors.action : colors.border, width: 2),
      ),
      child: selected ? Center(child: LineIcon(CozyIcon.check, size: 14, strokeWidth: 3, color: colors.onAction)) : null,
    );
  }
}
