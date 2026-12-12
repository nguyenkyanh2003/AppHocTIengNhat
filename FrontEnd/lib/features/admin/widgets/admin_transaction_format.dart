import '../../../core/utils/vnd.dart';
import '../models/admin_transaction.dart';

/// Cùng cách viết tiền với trang Gói dịch vụ, để quản trị viên và người học
/// thấy một con số giống hệt nhau.
String formatTransactionCurrency(num amount) => formatVnd(amount);

String formatTransactionDate(DateTime? date) {
  if (date == null) return '—';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}:${two(date.minute)}';
}

String transactionPaymentIcon(String method) => switch (method) {
      'MOMO' => 'M',
      'VNPAY' => 'V',
      'BANK' => 'B',
      'CARD' => 'C',
      _ => '₫',
    };

/// Bước tiếp theo quản trị viên làm được với một giao dịch: `(trạng thái mới, nhãn)`.
List<(String, String)> transactionNextSteps(AdminTransaction transaction) => switch (transaction.status) {
      'pending' || 'processing' => const [('completed', 'Xác nhận'), ('failed', 'Từ chối')],
      'completed' => const [('refunded', 'Đánh dấu hoàn tiền')],
      _ => const [],
    };
