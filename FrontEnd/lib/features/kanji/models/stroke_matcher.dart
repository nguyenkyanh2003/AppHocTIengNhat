import 'dart:math' as math;
import 'dart:ui';

import 'kanji_strokes.dart';

/// Kết quả so một nét người học vẽ với nét mẫu.
enum StrokeVerdict {
  /// Đúng vị trí, đúng hướng, đúng dáng.
  correct,

  /// Đúng chỗ đúng dáng nhưng viết ngược chiều (vd. ngang từ phải sang trái).
  reversed,

  /// Lệch chỗ hoặc sai dáng — thường là viết nhầm sang nét khác.
  mismatch,

  /// Chỉ chạm hoặc chấm một cái, chưa thành nét.
  tooShort,
}

/// So nét người học vẽ với nét mẫu, cùng trong khung toạ độ 109 × 109 của
/// KanjiVG. Kiểm ba điều như các app luyện viết (Skritter, Ringotan, Hanzi
/// Writer): điểm đặt bút, điểm nhấc bút và dáng nét dọc đường đi.
///
/// [leniency] > 1 là dễ hơn (nới mọi ngưỡng theo tỉ lệ), < 1 là khó hơn.
StrokeVerdict matchStroke(List<Offset> drawn, List<Offset> reference, {double leniency = 1}) {
  if (drawn.length < 2 || _length(drawn) < 4) return StrokeVerdict.tooShort;

  final user = resampleStroke(drawn, KanjiStrokes.samples);
  final target = resampleStroke(reference, KanjiStrokes.samples);

  // Ngưỡng tính theo khung 109: lệch đầu/cuối nét tới ~1/5 ô, lệch dáng trung
  // bình tới ~1/7 ô vẫn tính là đúng — tay viết trên điện thoại không chuẩn
  // như bút, mà nhầm sang nét khác thì lệch xa hơn nhiều.
  final endTolerance = 21 * leniency;
  final shapeTolerance = 15 * leniency;

  final forward = _meanDistance(user, target);
  final backward = _meanDistance(user, target.reversed.toList());
  final startOk = (user.first - target.first).distance <= endTolerance;
  final endOk = (user.last - target.last).distance <= endTolerance;

  // Nét dài phải được vẽ đủ dài: chấm một cái giữa nét ngang dài không tính.
  final targetLength = _length(target);
  final ratio = _length(user) / math.max(targetLength, 1);
  final lengthOk = targetLength < 15 || (ratio > 0.45 && ratio < 2.2);

  if (startOk && endOk && forward <= shapeTolerance && lengthOk) return StrokeVerdict.correct;
  if (backward <= shapeTolerance && backward < forward && lengthOk) return StrokeVerdict.reversed;
  return StrokeVerdict.mismatch;
}

/// [count] điểm cách đều theo chiều dài dọc đường gấp khúc [points].
List<Offset> resampleStroke(List<Offset> points, int count) {
  if (points.length < 2) return List.filled(count, points.isEmpty ? Offset.zero : points.first);
  final total = _length(points);
  if (total == 0) return List.filled(count, points.first);

  final result = <Offset>[points.first];
  final step = total / (count - 1);
  var walked = 0.0;
  var target = step;
  for (var i = 1; i < points.length && result.length < count; i++) {
    final a = points[i - 1];
    final b = points[i];
    final segment = (b - a).distance;
    while (segment > 0 && walked + segment >= target && result.length < count) {
      final t = (target - walked) / segment;
      result.add(Offset.lerp(a, b, t)!);
      target += step;
    }
    walked += segment;
  }
  while (result.length < count) {
    result.add(points.last);
  }
  return result;
}

double _length(List<Offset> points) {
  var total = 0.0;
  for (var i = 1; i < points.length; i++) {
    total += (points[i] - points[i - 1]).distance;
  }
  return total;
}

double _meanDistance(List<Offset> a, List<Offset> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += (a[i] - b[i]).distance;
  }
  return sum / a.length;
}
