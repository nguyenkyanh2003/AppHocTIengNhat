import 'dart:math' as math;
import 'dart:ui';

import 'stroke_matcher.dart';

/// Nhận chữ viết tay bằng cách so nét với nét mẫu KanjiVG của từng chữ ứng viên.
///
/// Không cần đúng thứ tự nét: mỗi nét vẽ được ghép với nét mẫu giống nó nhất
/// chưa dùng (thứ tự gần nhau được ưu tiên nhẹ). Cả hai bên được đưa về khung
/// đơn vị theo hộp bao, nên viết lệch góc hay to nhỏ khác nhau vẫn so được.

/// Số điểm mỗi nét khi so; ít hơn khi chấm từng nét để so cả nghìn chữ vẫn nhanh.
const _points = 12;

/// Phạt cho mỗi nét thiếu hoặc thừa so với chữ mẫu (khung đơn vị).
const _strokePenalty = 0.22;

/// Phạt nhẹ khi ghép hai nét cách xa nhau về thứ tự.
const _orderPenalty = 0.008;

/// Nét vẽ ngược chiều vẫn tính, nhưng kém hơn nét cùng chiều.
const _reversedPenalty = 0.06;

/// Nét của một chữ, đã lấy mẫu đều và đưa về khung đơn vị — tính một lần.
class HandwritingShape {
  HandwritingShape._(this.strokes);

  factory HandwritingShape.fromStrokes(List<List<Offset>> strokes) =>
      HandwritingShape._(_normalize([for (final stroke in strokes) resampleStroke(stroke, _points)]));

  final List<List<Offset>> strokes;

  int get strokeCount => strokes.length;
}

/// Đưa mọi nét về khung 1 × 1, giữ tỉ lệ, tâm hộp bao ở giữa khung.
List<List<Offset>> _normalize(List<List<Offset>> strokes) {
  final all = strokes.expand((stroke) => stroke);
  if (all.isEmpty) return strokes;
  var left = double.infinity, top = double.infinity, right = -double.infinity, bottom = -double.infinity;
  for (final point in all) {
    left = math.min(left, point.dx);
    top = math.min(top, point.dy);
    right = math.max(right, point.dx);
    bottom = math.max(bottom, point.dy);
  }
  final size = math.max(right - left, bottom - top);
  final scale = size < 1e-6 ? 1.0 : 1 / size;
  final center = Offset((left + right) / 2, (top + bottom) / 2);
  return [
    for (final stroke in strokes) [for (final point in stroke) (point - center) * scale + const Offset(0.5, 0.5)],
  ];
}

double _mean(List<Offset> a, List<Offset> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += (a[i] - b[i]).distance;
  }
  return sum / a.length;
}

double _strokeDistance(List<Offset> drawn, List<Offset> reference) {
  final forward = _mean(drawn, reference);
  final backward = _mean(drawn, reference.reversed.toList()) + _reversedPenalty;
  return math.min(forward, backward);
}

/// Khoảng cách giữa chữ vẽ và một chữ mẫu: càng nhỏ càng giống; `null` khi số
/// nét lệch quá xa để đáng so.
double? handwritingDistance(HandwritingShape drawn, HandwritingShape reference) {
  final n = drawn.strokeCount;
  final s = reference.strokeCount;
  if (n == 0 || s == 0 || (n - s).abs() > math.max(2, n ~/ 3)) return null;

  final used = List.filled(s, false);
  var total = 0.0;
  for (var i = 0; i < n; i++) {
    var best = double.infinity;
    var bestIndex = -1;
    for (var j = 0; j < s; j++) {
      if (used[j]) continue;
      final cost = _strokeDistance(drawn.strokes[i], reference.strokes[j]) + _orderPenalty * (i - j).abs();
      if (cost < best) {
        best = cost;
        bestIndex = j;
      }
    }
    if (bestIndex < 0) {
      total += _strokePenalty; // vẽ thừa nét so với chữ mẫu
    } else {
      used[bestIndex] = true;
      total += best;
    }
  }
  total += _strokePenalty * used.where((taken) => !taken).length;
  return total / math.max(n, s);
}

/// [limit] chữ giống nét vẽ nhất, giống nhất trước.
List<T> rankHandwriting<T>(
  List<List<Offset>> drawn,
  Iterable<(T, HandwritingShape)> candidates, {
  int limit = 10,
}) {
  final strokes = [for (final stroke in drawn) if (stroke.length > 1) stroke];
  if (strokes.isEmpty) return const [];
  final shape = HandwritingShape.fromStrokes(strokes);
  final scored = <(T, double)>[
    for (final (item, reference) in candidates)
      if (handwritingDistance(shape, reference) case final distance?) (item, distance),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final (item, _) in scored.take(limit)) item];
}
