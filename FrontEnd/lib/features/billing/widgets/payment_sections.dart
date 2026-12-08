import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/payment_plan.dart';
import '../../../shared/widgets/cozy_marks.dart';
import 'payment_faq_item.dart';

/// Đầu trang chọn gói.
class PaymentHeader extends StatelessWidget {
  const PaymentHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Gói dịch vụ'),
          const SizedBox(height: AppSpacing.xs),
          Text('Chọn gói phù hợp', style: AppTypography.heroDisplay(size: AppTypography.headline, color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Mở khóa tất cả tính năng học tập',
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Gói người dùng đang dùng. Mọi tài khoản bắt đầu ở gói miễn phí; gói trả phí
/// chỉ có sau khi quản trị viên duyệt yêu cầu.
class PaymentCurrentPlan extends StatelessWidget {
  const PaymentCurrentPlan({super.key});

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
          children: [
            const IconSquare(Icons.info_outline),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gói hiện tại',
                    style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary),
                  ),
                  Text(
                    'Bạn đang sử dụng: Gói Cơ Bản (Miễn phí)',
                    style: AppTypography.ui(size: AppTypography.caption, color: colors.textSecondary),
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
                  question: 'Yêu cầu được xử lý như thế nào?',
                  answer: 'Yêu cầu sẽ ở trạng thái chờ cho đến khi quản trị viên xác nhận.',
                ),
                Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                PaymentFaqItem(
                  question: 'Tôi có thể kiểm tra ở đâu?',
                  answer: 'Bạn có thể xem trạng thái trong phần lịch sử giao dịch.',
                ),
                Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                PaymentFaqItem(
                  question: 'Ứng dụng đã thanh toán tự động chưa?',
                  answer: 'Chưa. Phiên bản đồ án hiện tạo yêu cầu để quản trị viên duyệt, không tự động thu tiền.',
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
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Xác nhận đăng ký'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bạn chắc chắn muốn nâng cấp không?'),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Gói: ${plan.name}\nChi phí: ${plan.price}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Xác nhận'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
