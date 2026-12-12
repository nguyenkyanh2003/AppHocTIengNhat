import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/payment_plan.dart';
import 'payment_faq_item.dart';

/// Đầu trang chọn gói. Câu dưới tiêu đề nói thẳng điều người học cần biết
/// trước khi chọn: gói trả phí không mở thêm gì.
class PaymentHeader extends StatelessWidget {
  const PaymentHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Chọn gói phù hợp', style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Mọi tài khoản đều dùng được toàn bộ tính năng. Gói trả phí là cách ủng hộ dự án.',
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// Ghi chú ngay trên nút gửi: ứng dụng chưa nối cổng thanh toán, nên gửi yêu
/// cầu không trừ tiền.
class PaymentRequestNote extends StatelessWidget {
  const PaymentRequestNote({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: CozyPanel(
        color: colors.surfaceVariant,
        radius: 16,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconSquare(Icons.info_outline),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chưa có cổng thanh toán',
                    style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Yêu cầu bạn gửi được lưu lại để quản trị viên xác nhận. Ứng dụng không trừ tiền tự động.',
                    style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Câu hỏi thường gặp về đăng ký gói.
class PaymentFaqSection extends StatelessWidget {
  const PaymentFaqSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel('Câu hỏi thường gặp'),
          SizedBox(height: AppSpacing.sm),
          CozyPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                PaymentFaqItem(
                  question: 'Gói trả phí có thêm tính năng không?',
                  answer: 'Không. Mọi tài khoản đều dùng được toàn bộ tính năng; gói trả phí chỉ để ủng hộ dự án.',
                ),
                Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                PaymentFaqItem(
                  question: 'Gửi yêu cầu xong thì sao?',
                  answer: 'Yêu cầu ở trạng thái chờ cho đến khi quản trị viên xác nhận hoặc từ chối. '
                      'Ứng dụng không lưu thẻ và không tự trừ tiền.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hỏi lại trước khi gửi yêu cầu đăng ký [plan].
Future<bool> confirmPaymentPlan(BuildContext context, PaymentPlan plan) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Gửi yêu cầu đăng ký?'),
      content: Text(
        '${plan.name} · ${plan.price}\n\n'
        'Yêu cầu được lưu để quản trị viên xác nhận. Ứng dụng không trừ tiền tự động.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Huỷ')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Gửi yêu cầu')),
      ],
    ),
  );
  return confirmed ?? false;
}
