import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import 'svg_path.dart';

String _rect(double x, double y, double w, double h, double r) =>
    'M${x + r} ${y}h${w - 2 * r}a$r $r 0 0 1 $r ${r}v${h - 2 * r}'
    'a$r $r 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a$r $r 0 0 1 ${-r} ${-r}'
    'v${-(h - 2 * r)}a$r $r 0 0 1 $r ${-r}z';

String _circle(double cx, double cy, double r) =>
    'M${cx - r} ${cy}a$r $r 0 1 0 ${2 * r} 0a$r $r 0 1 0 ${-2 * r} 0z';

/// Bộ icon nét mảnh của bản thiết kế Japanese Cozy, khung 24 × 24.
///
/// Icon Material đặc và tròn trịa, đứng cạnh chữ Nunito Sans mảnh trông như
/// mượn từ app khác. Các icon này chép nguyên nét SVG của bản thiết kế.
enum CozyIcon implements LineIconData {
  back(['M15 5l-7 7 7 7']),
  close(['M6 6l12 12M18 6L6 18']),
  chevronRight(['M9 5l7 7-7 7']),
  arrowRight(['M5 12h14M13 6l6 6-6 6']),
  arrowLeft(['M19 12H5M11 6l-6 6 6 6']),
  speaker(['M4 9v6h4l5 4V5L8 9z', 'M16.5 8.5a5 5 0 0 1 0 7']),
  speakerLoud(['M4 9v6h4l5 4V5L8 9z', 'M16.5 8.5a5 5 0 0 1 0 7', 'M19 6a8.5 8.5 0 0 1 0 12']),
  bookmark(['M6 3h12v18l-6-4-6 4z']),
  brush(['M4 20c4 0 6-2 7-5l8-8a2.1 2.1 0 0 0-3-3l-8 8c-3 1-4 3-4 8z']),
  pencil(['M4 20l4-1 11-11-3-3L5 16z']),
  plus(['M12 5v14M5 12h14']),
  check(['M5 12l5 5 9-10']),
  undo(['M9 14L4 9l5-5', 'M4 9h11a5 5 0 0 1 0 10h-3']),
  home(['M4 11l8-7 8 7v9a1 1 0 0 1-1 1h-5v-6h-4v6H5a1 1 0 0 1-1-1z']),
  book(['M5 4h11a3 3 0 0 1 3 3v13H8a3 3 0 0 1-3-3z', 'M5 17a3 3 0 0 1 3-3h11']),
  grammar(['M4 6h16 M4 12h10 M4 18h13']),
  bulb(['M9 17c0-2.4-3-3.7-3-7a6 6 0 0 1 12 0c0 3.3-3 4.6-3 7z', 'M10 20.5h4']),
  bars(['M5 20v-7M12 20V5M19 20v-10']),
  bell(['M6 16V11a6 6 0 0 1 12 0v5l2 2H4z', 'M10 21h4']),
  flag(['M6 2h12v20l-6-4.5L6 22z'], filled: true),
  play(['M8 5v14l11-7z'], filled: true),
  pause(['M7 5h3v14H7z', 'M14 5h3v14h-3z'], filled: true),
  ;

  const CozyIcon(this.paths, {this.filled = false});

  @override
  final List<String> paths;

  /// Tô đặc thay vì vẽ nét.
  @override
  final bool filled;

  static final cards = _Composite([_rect(3, 7, 13, 14, 2), 'M8 3h11a2 2 0 0 1 2 2v12']);
  static final person = _Composite([_circle(12, 8, 4), 'M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6']);
  static final search = _Composite([_circle(11, 11, 7), 'M20 20l-4-4']);
  static final grid = _Composite([
    _rect(4, 4, 7, 7, 1.5),
    _rect(13, 4, 7, 7, 1.5),
    _rect(4, 13, 7, 7, 1.5),
    _rect(13, 13, 7, 7, 1.5),
  ]);
  static final news = _Composite([_rect(3, 4, 18, 16, 2), 'M7 8h10M7 12h10M7 16h6']);
  static final lock = _Composite([_rect(5, 11, 14, 9, 2), 'M8 11V8a4 4 0 0 1 8 0v3']);
  static final eye = _Composite(['M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z', _circle(12, 12, 3)]);
  static final eyeOff = _Composite([
    'M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z',
    _circle(12, 12, 3),
    'M4 4l16 16',
  ]);
  static final info = _Composite([_circle(12, 12, 9), 'M12 11v6', 'M12 7.5h.01']);
  static final target = _Composite([_circle(12, 12, 8), _circle(12, 12, 3)]);
  static final ring = _Composite([_circle(12, 12, 7)]);
  static final headphones = _Composite([
    'M4 15v-3a8 8 0 0 1 16 0v3',
    _rect(3, 14, 4, 7, 1.5),
    _rect(17, 14, 4, 7, 1.5),
  ]);
}

/// Icon ghép từ hình chữ nhật / tròn (không gói được trong `const enum`).
class _Composite implements LineIconData {
  _Composite(this.paths);

  @override
  final List<String> paths;

  @override
  bool get filled => false;
}

/// Dữ liệu một icon nét: danh sách chuỗi `d` của SVG.
abstract interface class LineIconData {
  List<String> get paths;
  bool get filled;
}

/// Vẽ một icon nét mảnh. Màu và cỡ mặc định lấy từ [IconTheme], như [Icon].
///
/// Icon chỉ để trang trí: nghĩa của nút nằm ở `tooltip` hay `semanticLabel`
/// của nút chứa nó, nên icon không tự đọc gì cho trình đọc màn hình.
class LineIcon extends StatelessWidget {
  const LineIcon(this.icon, {super.key, this.size, this.color, this.strokeWidth = 1.8});

  /// [CozyIcon] hoặc một icon ghép như [CozyIcon.person].
  final LineIconData icon;
  final double? size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(side),
        painter: _LineIconPainter(icon, color ?? theme.color ?? context.colors.textPrimary, strokeWidth),
      ),
    );
  }
}

class _LineIconPainter extends CustomPainter {
  _LineIconPainter(this.data, this.color, this.strokeWidth);

  final LineIconData data;
  final Color color;
  final double strokeWidth;

  static final Map<String, Path> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = data.filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final d in data.paths) {
      canvas.drawPath(_cache.putIfAbsent(d, () => parseSvgPath(d)), paint);
    }
  }

  @override
  bool shouldRepaint(_LineIconPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth || old.data.paths != data.paths;
}
