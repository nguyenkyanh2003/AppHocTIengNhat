/// Nhãn thứ ngắn dưới cột biểu đồ: `T2`…`T7`, `CN`.
String weekdayShort(DateTime date) => date.weekday == DateTime.sunday ? 'CN' : 'T${date.weekday + 1}';

/// Tên thứ trong câu: "thứ Sáu", "Chủ nhật".
String weekdayName(DateTime date) => const [
      'thứ Hai',
      'thứ Ba',
      'thứ Tư',
      'thứ Năm',
      'thứ Sáu',
      'thứ Bảy',
      'Chủ nhật',
    ][date.weekday - 1];

/// `7/12` — ngày/tháng không số 0 đầu, như cách viết tay.
String dayMonth(DateTime date) => '${date.day}/${date.month}';
