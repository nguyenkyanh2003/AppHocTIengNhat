import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

/// Một dòng "nhãn — giá trị" trong thẻ và hộp chi tiết của trang quản trị.
class AdminDetailRow extends StatelessWidget {
  const AdminDetailRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: TextStyle(color: context.colors.textSecondary))),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: SelectableText(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
