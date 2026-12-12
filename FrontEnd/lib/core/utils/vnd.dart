/// Số tiền VND theo cách viết của người Việt: `79000` → `79.000 ₫`.
///
/// Dấu ₫ đứng sau, cách số bằng một khoảng trắng không ngắt dòng để không bị
/// đẩy xuống dòng riêng khi chỗ hẹp.
String formatVnd(num amount) {
  final digits = amount.round().abs().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (match) => '${match[1]}.',
      );
  return '${amount < 0 ? '-' : ''}$digits ₫';
}
