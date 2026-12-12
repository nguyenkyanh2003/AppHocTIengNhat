import '../../../core/utils/vnd.dart';

/// Một gói trên trang Gói dịch vụ.
///
/// Bản đồ án mở mọi tính năng cho mọi tài khoản và chưa nối cổng thanh toán:
/// đăng ký gói trả phí chỉ tạo một yêu cầu để quản trị viên xác nhận, không mở
/// khoá gì thêm. Vì vậy [features] chỉ được ghi điều đang có thật.
class PaymentPlan {
  const PaymentPlan({
    required this.id,
    required this.name,
    required this.mark,
    required this.amount,
    this.period,
    required this.features,
  });

  /// Mã gói gửi lên server (`package_id`); giữ nguyên để khớp dữ liệu cũ.
  final String id;
  final String name;

  /// Chữ đóng dấu trên thẻ gói.
  final String mark;
  final int amount;

  /// Kỳ trả tiền, như "tháng"; gói miễn phí không có.
  final String? period;
  final List<String> features;

  bool get isFree => amount == 0;
  String get price => isFree ? 'Miễn phí' : '${formatVnd(amount)}/$period';
}

const paymentPlans = [
  PaymentPlan(
    id: 'basic',
    name: 'Gói cơ bản',
    mark: '初',
    amount: 0,
    features: [
      'Toàn bộ bài học, từ vựng, kanji và ngữ pháp',
      'Ôn tập theo lịch, luyện nghe và thi thử JLPT',
      'Đọc tin tức có cách đọc trên chữ Hán',
    ],
  ),
  PaymentPlan(
    id: 'pro',
    name: 'Gói tháng',
    mark: '月',
    amount: 79000,
    period: 'tháng',
    features: [
      'Mọi tính năng như gói Cơ bản',
      'Ủng hộ dự án theo từng tháng',
    ],
  ),
  PaymentPlan(
    id: 'premium',
    name: 'Gói năm',
    mark: '年',
    amount: 790000,
    period: 'năm',
    features: [
      'Mọi tính năng như gói Cơ bản',
      'Trả một lần cho 12 tháng, bằng giá 10 tháng',
    ],
  ),
];
