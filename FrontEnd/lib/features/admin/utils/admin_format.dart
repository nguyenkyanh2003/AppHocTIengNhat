/// Ngày dạng `d/M/yyyy`; không có ngày thì là [fallback].
String adminDate(DateTime? date, {String fallback = 'Chưa có'}) =>
    date == null ? fallback : '${date.day}/${date.month}/${date.year}';

/// Ngày kèm giờ phút, cho thứ cần biết trong ngày (giao dịch).
String adminDateTime(DateTime? date) {
  if (date == null) return '—';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}:${two(date.minute)}';
}
