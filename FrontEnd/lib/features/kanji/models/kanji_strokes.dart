import 'dart:ui';

/// Nét viết của một chữ Kanji, đọc từ `stroke_order_svg` (SVG rút gọn từ
/// KanjiVG: mỗi nét một `<path>` theo đúng thứ tự và hướng viết, khung 109 × 109,
/// bộ thủ ở `data-radical`, các thành phần cấp một ở `data-parts`).
class KanjiStrokes {
  KanjiStrokes._(this.paths, this.points, this.radical);

  /// Cạnh khung toạ độ của KanjiVG.
  static const double box = 109;

  /// Số điểm lấy mẫu dọc mỗi nét, dùng để so nét người học vẽ.
  static const int samples = 32;

  /// Đường của từng nét, toạ độ trong khung [box].
  final List<Path> paths;

  /// [samples] điểm cách đều dọc từng nét, từ điểm đặt bút tới điểm nhấc bút.
  final List<List<Offset>> points;

  /// Bộ thủ, ví dụ `言` của 語; `null` khi dữ liệu không ghi.
  final String? radical;

  int get count => paths.length;

  /// Các thành phần cấp một của chữ (家 → 宀, 豕) đọc từ `data-parts`; rỗng khi
  /// chữ đơn hoặc dữ liệu nạp trước khi có thuộc tính này. Chỉ đọc thuộc tính,
  /// không dựng nét — trang chi tiết gọi được mà không tốn công vẽ.
  static List<String> partsOf(String? svg) {
    final raw = svg == null ? null : RegExp(r'data-parts="([^"]+)"').firstMatch(svg)?[1];
    final parts = raw?.split(' ').where((part) => part.isNotEmpty).toList() ?? const <String>[];
    return parts.length >= 2 ? parts : const [];
  }

  /// `null` khi chữ chưa có dữ liệu nét hoặc dữ liệu hỏng — màn hình báo "chưa
  /// có dữ liệu nét" thay vì vẽ một chữ sai.
  static KanjiStrokes? parse(String? svg) {
    if (svg == null || svg.isEmpty) return null;
    try {
      final paths = [
        for (final match in RegExp(r'<path\b[^>]*\sd="([^"]+)"').allMatches(svg)) parseSvgPathData(match[1]!),
      ];
      if (paths.isEmpty) return null;
      final radical = RegExp(r'data-radical="([^"]+)"').firstMatch(svg)?[1];
      return KanjiStrokes._(paths, [for (final path in paths) samplePath(path, samples)], radical);
    } on FormatException {
      return null;
    }
  }
}

/// [count] điểm cách đều theo chiều dài dọc [path], theo hướng vẽ.
List<Offset> samplePath(Path path, int count) {
  final metrics = path.computeMetrics().toList();
  final total = metrics.fold<double>(0, (sum, metric) => sum + metric.length);
  if (total == 0) return List.filled(count, Offset.zero);

  final points = <Offset>[];
  for (var i = 0; i < count; i++) {
    var distance = total * i / (count - 1);
    for (final metric in metrics) {
      if (distance <= metric.length || identical(metric, metrics.last)) {
        points.add(metric.getTangentForOffset(distance.clamp(0, metric.length))!.position);
        break;
      }
      distance -= metric.length;
    }
  }
  return points;
}

final _token = RegExp(r'[MmLlHhVvCcSsQqTtZz]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?');
final _command = RegExp(r'^[A-Za-z]$');

/// Dữ liệu `d` của một `<path>` SVG → [Path]. Hỗ trợ các lệnh M, L, H, V, C, S,
/// Q, T, Z (cả dạng tuyệt đối lẫn tương đối) — đủ cho dữ liệu KanjiVG.
///
/// @throws FormatException khi dữ liệu không đúng cú pháp.
Path parseSvgPathData(String data) {
  final tokens = [for (final match in _token.allMatches(data)) match[0]!];
  final path = Path();
  var index = 0;
  String? command;
  var current = Offset.zero;
  var start = Offset.zero;
  Offset? lastCubic;
  Offset? lastQuad;

  double number() {
    if (index >= tokens.length || _command.hasMatch(tokens[index])) {
      throw FormatException('Thiếu số sau lệnh $command', data);
    }
    return double.parse(tokens[index++]);
  }

  Offset point(bool relative) {
    final value = Offset(number(), number());
    return relative ? current + value : value;
  }

  while (index < tokens.length) {
    if (_command.hasMatch(tokens[index])) {
      command = tokens[index++];
    } else if (command == null) {
      throw FormatException('Đường không bắt đầu bằng lệnh', data);
    }
    final relative = command == command.toLowerCase();
    Offset? cubic;
    Offset? quad;

    switch (command.toUpperCase()) {
      case 'M':
        current = start = point(relative);
        path.moveTo(current.dx, current.dy);
        // Các cặp số theo sau M là lệnh L ngầm.
        command = relative ? 'l' : 'L';
      case 'L':
        current = point(relative);
        path.lineTo(current.dx, current.dy);
      case 'H':
        final x = number();
        current = Offset(relative ? current.dx + x : x, current.dy);
        path.lineTo(current.dx, current.dy);
      case 'V':
        final y = number();
        current = Offset(current.dx, relative ? current.dy + y : y);
        path.lineTo(current.dx, current.dy);
      case 'C':
        final c1 = point(relative);
        final c2 = point(relative);
        final end = point(relative);
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
        cubic = c2;
        current = end;
      case 'S':
        final c1 = lastCubic == null ? current : current * 2 - lastCubic;
        final c2 = point(relative);
        final end = point(relative);
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
        cubic = c2;
        current = end;
      case 'Q':
        final c = point(relative);
        final end = point(relative);
        path.quadraticBezierTo(c.dx, c.dy, end.dx, end.dy);
        quad = c;
        current = end;
      case 'T':
        final c = lastQuad == null ? current : current * 2 - lastQuad;
        final end = point(relative);
        path.quadraticBezierTo(c.dx, c.dy, end.dx, end.dy);
        quad = c;
        current = end;
      case 'Z':
        path.close();
        current = start;
        if (index < tokens.length && !_command.hasMatch(tokens[index])) {
          throw FormatException('Số thừa sau lệnh Z', data);
        }
      default:
        throw FormatException('Lệnh không hỗ trợ: $command', data);
    }
    lastCubic = cubic;
    lastQuad = quad;
  }
  return path;
}
