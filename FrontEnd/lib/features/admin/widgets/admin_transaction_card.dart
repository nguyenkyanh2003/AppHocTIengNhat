import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/vnd.dart';
import '../models/admin_transaction.dart';
import 'admin_transaction_actions.dart';
import 'admin_transaction_status_badge.dart';

/// Một giao dịch ở khổ hẹp.
class AdminTransactionCard extends StatelessWidget {
  const AdminTransactionCard({super.key, required this.transaction});

  final AdminTransaction transaction;

  /// Chữ đại diện phương thức thanh toán trong vòng tròn đầu thẻ.
  String get _methodMark => switch (transaction.paymentMethod) {
        'MOMO' => 'M',
        'VNPAY' => 'V',
        'BANK' => 'B',
        'CARD' => 'C',
        _ => '₫',
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ExpansionTile(
        leading: CircleAvatar(child: Text(_methodMark)),
        title: Row(
          children: [
            Expanded(child: Text(transaction.userName, style: const TextStyle(fontWeight: FontWeight.bold))),
            const SizedBox(width: AppSpacing.sm),
            AdminTransactionStatusBadge(status: transaction.status),
          ],
        ),
        subtitle: Text('${transaction.title} · ${formatVnd(transaction.amount)}'),
        childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        children: [
          AdminTransactionBody(
            transaction: transaction,
            onStep: (step) => runAdminTransactionStep(context, step, transaction),
          ),
        ],
      ),
    );
  }
}
