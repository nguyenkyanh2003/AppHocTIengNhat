import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/vnd.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../models/admin_transaction.dart';
import '../providers/admin_transactions_provider.dart';
import '../utils/admin_format.dart';
import 'admin_detail_row.dart';
import 'admin_feedback.dart';

/// Bước quản trị viên làm được với một giao dịch. Bước nào cũng là bước cuối:
/// server không cho lùi trạng thái, nên luôn hỏi lại trước.
enum AdminTransactionStep {
  approve('Xác nhận', status: 'completed', question: 'Xác nhận đã nhận tiền?'),
  reject('Từ chối', status: 'failed', question: 'Từ chối giao dịch?', danger: true),
  refund('Đánh dấu hoàn tiền', status: 'refunded', question: 'Đánh dấu đã hoàn tiền?', danger: true);

  const AdminTransactionStep(this.label, {required this.status, required this.question, this.danger = false});

  final String label;
  final String status;
  final String question;
  final bool danger;

  static List<AdminTransactionStep> of(AdminTransaction transaction) => switch (transaction.status) {
        _ when transaction.isOpen => const [approve, reject],
        'completed' => const [refund],
        _ => const [],
      };
}

/// Hỏi lại rồi chuyển [transaction] sang bước [step]. [context] phải nằm dưới
/// [AdminTransactionsProvider] của màn quản lý giao dịch.
Future<void> runAdminTransactionStep(
  BuildContext context,
  AdminTransactionStep step,
  AdminTransaction transaction,
) async {
  final transactions = context.read<AdminTransactionsProvider>();
  final confirmed = await confirmAdminAction(
    context,
    title: step.question,
    message: '${transaction.userName} · ${transaction.title} · ${formatVnd(transaction.amount)}. '
        'Thao tác này không hoàn tác được.',
    confirmLabel: step.label,
    danger: step.danger,
  );
  if (!confirmed || !context.mounted) return;
  await runAdminWrite(
    context,
    () => transactions.updateStatus(transaction, step.status),
    done: 'Đã cập nhật giao dịch.',
  );
}

/// Hộp chi tiết của một giao dịch, mở từ dòng của bảng.
Future<void> showAdminTransactionDetails(BuildContext context, AdminTransaction transaction) async {
  final step = await showAppDialog<AdminTransactionStep>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('${transaction.title} · ${formatVnd(transaction.amount)}'),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDetailRow('Người dùng', transaction.userName),
            AdminDetailRow(
              'Trạng thái',
              AdminTransactionsProvider.statuses[transaction.status] ?? transaction.status,
            ),
            AdminTransactionBody(transaction: transaction, onStep: (step) => Navigator.pop(context, step)),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
    ),
  );
  if (step != null && context.mounted) await runAdminTransactionStep(context, step, transaction);
}

/// Thông tin thanh toán và các nút xử lý: phần mở rộng của thẻ, và phần dưới của
/// hộp chi tiết.
class AdminTransactionBody extends StatelessWidget {
  const AdminTransactionBody({super.key, required this.transaction, required this.onStep});

  final AdminTransaction transaction;
  final ValueChanged<AdminTransactionStep> onStep;

  @override
  Widget build(BuildContext context) {
    final steps = AdminTransactionStep.of(transaction);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminDetailRow('Email', transaction.userEmail),
        AdminDetailRow('Phương thức', transaction.paymentMethod),
        AdminDetailRow('Thời gian', adminDateTime(transaction.createdAt)),
        AdminDetailRow('Mã giao dịch', transaction.id),
        if (transaction.description.isNotEmpty) AdminDetailRow('Nội dung', transaction.description),
        if (transaction.notes.isNotEmpty) AdminDetailRow('Ghi chú', transaction.notes),
        if (steps.isNotEmpty) ...[
          AppGap.md,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final step in steps)
                step.danger
                    ? OutlinedButton(onPressed: () => onStep(step), child: Text(step.label))
                    : FilledButton(onPressed: () => onStep(step), child: Text(step.label)),
            ],
          ),
        ],
      ],
    );
  }
}

/// Menu thao tác của một dòng trong bảng giao dịch; không còn bước nào thì ẩn.
class AdminTransactionMenu extends StatelessWidget {
  const AdminTransactionMenu({super.key, required this.transaction});

  final AdminTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final steps = AdminTransactionStep.of(transaction);
    if (steps.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<AdminTransactionStep>(
      tooltip: 'Thao tác',
      onSelected: (step) => runAdminTransactionStep(context, step, transaction),
      itemBuilder: (context) => [for (final step in steps) PopupMenuItem(value: step, child: Text(step.label))],
    );
  }
}
