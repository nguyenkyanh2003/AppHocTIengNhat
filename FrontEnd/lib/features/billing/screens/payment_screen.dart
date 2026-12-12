import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/payment_plan.dart';
import '../providers/payment_provider.dart';
import '../widgets/payment_plan_card.dart';
import '../widgets/payment_sections.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PaymentProvider(),
      child: const _PaymentView(),
    );
  }
}

class _PaymentView extends StatelessWidget {
  const _PaymentView();

  @override
  Widget build(BuildContext context) {
    final payment = context.watch<PaymentProvider>();
    final plan = payment.selectedPlan;

    return AppScaffold(
      title: 'Gói dịch vụ',
      body: SingleChildScrollView(
        child: ContentPane(
          maxWidth: AppContentWidth.dashboard,
          child: Column(
            children: [
              const PaymentHeader(),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    for (final option in paymentPlans)
                      PaymentPlanCard(
                        plan: option,
                        isSelected: option.id == plan.id,
                        selectPlan: payment.selectPlan,
                      ),
                  ],
                ),
              ),
              const PaymentRequestNote(),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SizedBox(
                  width: double.infinity,
                  child: CozyPrimaryButton(
                    label: payment.isFreePlanSelected ? 'Bạn đang dùng ${plan.name}' : 'Gửi yêu cầu ${plan.name}',
                    trailingIcon: payment.isFreePlanSelected ? null : CozyIcon.arrowRight,
                    onPressed: payment.canSubmit ? () => _confirmAndSubmit(context, plan) : null,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const PaymentFaqSection(),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndSubmit(BuildContext context, PaymentPlan plan) async {
    final payment = context.read<PaymentProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmPaymentPlan(context, plan)) return;

    final error = await payment.submit();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? 'Đã gửi yêu cầu. Quản trị viên sẽ xác nhận; ứng dụng không trừ tiền tự động.'
              : 'Chưa gửi được yêu cầu: $error',
        ),
        backgroundColor: error == null ? AppColors.successStrong : AppColors.errorStrong,
      ),
    );
  }
}
