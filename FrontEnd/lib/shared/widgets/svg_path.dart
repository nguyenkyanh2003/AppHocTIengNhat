import 'dart:ui';

/// Đọc thuộc tính `d` của một `<path>` SVG thành [Path] của Flutter.
///
/// Hình minh hoạ (mèo Yuzu) và bộ icon nét mảnh của bản thiết kế Japanese Cozy
/// được vẽ bằng SVG. Chép nguyên chuỗi `d` sang đây thay vì dịch tay từng đường
/// cong thì hình trong app khớp đúng từng nét với bản thiết kế, và không phải
/// thêm thư viện SVG chỉ để vẽ vài chục đường.
///
/// Hỗ trợ đủ lệnh của SVG 1.1: M L H V C S Q T A Z, cả dạng tuyệt đối lẫn tương
/// đối. Chuỗi sai cú pháp thì phần đọc được vẫn được vẽ, phần còn lại bỏ qua.
Path parseSvgPath(String data) {
  final path = Path();
  final tokens = _tokenize(data);
  var index = 0;
  var command = '';
  var current = Offset.zero;
  var start = Offset.zero;
  // Điểm điều khiển cuối của lệnh cong trước, để S/T suy ra điểm đối xứng.
  Offset? lastCubic;
  Offset? lastQuad;

  bool hasNumber() => index < tokens.length && tokens[index] is double;
  double next() => tokens[index++] as double;

  while (index < tokens.length) {
    final token = tokens[index];
    if (token is String) {
      command = token;
      index++;
    } else if (command.isEmpty) {
      break;
    }
    final relative = command == command.toLowerCase();
    Offset point(double x, double y) =>
        relative ? current + Offset(x, y) : Offset(x, y);

    switch (command.toUpperCase()) {
      case 'M':
        if (!hasNumber()) return path;
        current = point(next(), next());
        start = current;
        path.moveTo(current.dx, current.dy);
        // Cặp số theo sau M là các lệnh L ngầm định.
        command = relative ? 'l' : 'L';
        lastCubic = lastQuad = null;
      case 'L':
        if (!hasNumber()) return path;
        current = point(next(), next());
        path.lineTo(current.dx, current.dy);
        lastCubic = lastQuad = null;
      case 'H':
        if (!hasNumber()) return path;
        final x = next();
        current = Offset(relative ? current.dx + x : x, current.dy);
        path.lineTo(current.dx, current.dy);
        lastCubic = lastQuad = null;
      case 'V':
        if (!hasNumber()) return path;
        final y = next();
        current = Offset(current.dx, relative ? current.dy + y : y);
        path.lineTo(current.dx, current.dy);
        lastCubic = lastQuad = null;
      case 'C':
        if (!hasNumber()) return path;
        final c1 = point(next(), next());
        final c2 = point(next(), next());
        final end = point(next(), next());
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
        lastCubic = c2;
        lastQuad = null;
        current = end;
      case 'S':
        if (!hasNumber()) return path;
        final c1 = lastCubic == null ? current : current * 2 - lastCubic;
        final c2 = point(next(), next());
        final end = point(next(), next());
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
        lastCubic = c2;
        lastQuad = null;
        current = end;
      case 'Q':
        if (!hasNumber()) return path;
        final control = point(next(), next());
        final end = point(next(), next());
        path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
        lastQuad = control;
        lastCubic = null;
        current = end;
      case 'T':
        if (!hasNumber()) return path;
        final control = lastQuad == null ? current : current * 2 - lastQuad;
        final end = point(next(), next());
        path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
        lastQuad = control;
        lastCubic = null;
        current = end;
      case 'A':
        if (!hasNumber()) return path;
        final rx = next();
        final ry = next();
        final rotation = next();
        final largeArc = next() != 0;
        final sweep = next() != 0;
        final end = point(next(), next());
        path.arcToPoint(
          end,
          radius: Radius.elliptical(rx, ry),
          rotation: rotation,
          largeArc: largeArc,
          clockwise: sweep,
        );
        lastCubic = lastQuad = null;
        current = end;
      case 'Z':
        path.close();
        current = start;
        lastCubic = lastQuad = null;
        // Z không nhận số; lệnh kế tiếp phải là chữ.
        command = '';
      default:
        return path;
    }
  }
  return path;
}

final _token = RegExp(r'[MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');

List<Object> _tokenize(String data) => [
      for (final match in _token.allMatches(data))
        double.tryParse(match.group(0)!) ?? match.group(0)!,
    ];
