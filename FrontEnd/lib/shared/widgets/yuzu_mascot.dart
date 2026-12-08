import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import 'svg_path.dart';

/// Năm dáng của Yuzu trong bản thiết kế Japanese Cozy.
enum YuzuPose {
  /// Ngồi, mắt híp cười — màn kết thúc phiên, chúc mừng nhẹ.
  sit,

  /// Cuộn tròn ngủ — "xong việc hôm nay", màn trống yên tĩnh.
  sleep,

  /// Ló đầu, mắt tròn — chào ở màn đăng nhập, chờ, gợi ý.
  peek,

  /// Quay lưng ngước nhìn — khoảng lặng, chưa có gì để xem.
  back,

  /// Giơ hai tay, có lấp lánh — đạt trọn điểm.
  cheer,
}

/// Yuzu (ゆず) — mèo tam thể của app: thân trắng kem, đốm cam và nâu sẫm, khăn
/// sage.
///
/// Mỗi dáng là bản chép nguyên nét SVG của bản thiết kế (khung 200 × 200), vẽ
/// lại bằng [parseSvgPath] nên sắc ở mọi cỡ và không thêm tài nguyên tải về.
/// Màu nhân vật cố định ở cả hai chế độ như một hình minh hoạ; viền mực đậm
/// giữ nhân vật tách khỏi nền tối.
class YuzuMascot extends StatelessWidget {
  const YuzuMascot({
    super.key,
    this.pose = YuzuPose.sit,
    this.size = 120,
    required this.semanticLabel,
  });

  final YuzuPose pose;

  /// Cạnh khung vuông.
  final double size;

  /// Mô tả cho trình đọc màn hình, ví dụ "Mèo Yuzu đang ngủ".
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: semanticLabel,
        child: ExcludeSemantics(
          child: CustomPaint(
            size: Size.square(size),
            painter: _YuzuPainter(pose),
          ),
        ),
      );
}

const _fur = AppPalette.yuzuFur;
const _orange = AppPalette.yuzuPatchOrange;
const _dark = AppPalette.yuzuPatchDark;
const _line = AppPalette.yuzuLine;
const _cheek = AppPalette.yuzuCheek;
const _nose = AppPalette.yuzuNose;
const _scarf = AppPalette.yuzuScarf;

/// Một nét vẽ: tô [fill], viền [stroke] dày [width], có thể cắt theo [clip].
class _Mark {
  const _Mark(this.d, {this.fill, this.stroke, this.width = 3, this.opacity = 1, this.clip});

  final String d;
  final Color? fill;
  final Color? stroke;
  final double width;
  final double opacity;
  final String? clip;
}

String _ellipse(double cx, double cy, double rx, double ry) =>
    'M${cx - rx} ${cy}a$rx $ry 0 1 0 ${2 * rx} 0a$rx $ry 0 1 0 ${-2 * rx} 0z';

String _circle(double cx, double cy, double r) => _ellipse(cx, cy, r, r);

/// Thân hoặc đầu: tô kem, rồi các đốm cắt theo chính hình đó, rồi viền.
List<_Mark> _patched(String shape, List<_Mark> patches) => [
      _Mark(shape, fill: _fur),
      for (final patch in patches) _Mark(patch.d, fill: patch.fill, clip: shape),
      _Mark(shape, stroke: _line),
    ];

_Mark _outlined(String d, Color fill, {double width = 3}) =>
    _Mark(d, fill: fill, stroke: _line, width: width);

_Mark _strokeOnly(String d, {Color color = _line, double width = 3, double opacity = 1}) =>
    _Mark(d, stroke: color, width: width, opacity: opacity);

final Map<YuzuPose, List<_Mark>> _poses = {
  YuzuPose.sit: [
    _strokeOnly('M138 170 C184 172 192 128 166 112', color: _dark, width: 12),
    ..._patched(_ellipse(100, 146, 50, 44), [
      _Mark(_circle(152, 150, 30), fill: _orange),
      _Mark(_circle(58, 176, 16), fill: _dark),
    ]),
    _outlined(_ellipse(84, 187, 13, 7), _fur),
    _outlined(_ellipse(116, 187, 13, 7), _fur),
    _outlined('M64 66 L66 28 L94 46 Z', _orange),
    _outlined('M136 66 L134 28 L106 46 Z', _dark),
    ..._patched(_circle(100, 82, 42), const [
      _Mark('M54 74 C58 48 82 38 100 41 C92 56 78 68 54 78 Z', fill: _orange),
      _Mark('M146 76 C144 50 126 39 106 40 C112 56 128 66 146 80 Z', fill: _dark),
    ]),
    _Mark(_circle(75, 99, 6), fill: _cheek, opacity: 0.7),
    _Mark(_circle(125, 99, 6), fill: _cheek, opacity: 0.7),
    _strokeOnly('M77 87 q7 6 14 0'),
    _strokeOnly('M109 87 q7 6 14 0'),
    const _Mark('M96 95 h8 l-4 4 z', fill: _nose, stroke: _nose, width: 1.5),
    _strokeOnly('M100 99 q-4 6 -9 4 M100 99 q4 6 9 4', width: 2.2),
    _outlined('M118 128 L128 160 L112 158 L106 132 Z', _scarf),
    _outlined('M62 114 C84 128 116 128 138 114 L140 126 C118 142 82 142 60 126 Z', _scarf),
  ],
  YuzuPose.sleep: [
    ..._patched(_ellipse(116, 146, 64, 38), [
      _Mark(_circle(138, 112, 34), fill: _orange),
      _Mark(_circle(180, 150, 20), fill: _dark),
    ]),
    _strokeOnly('M176 160 C166 190 96 192 70 176', color: _dark, width: 11),
    _outlined('M40 116 L38 84 L62 102 Z', _orange),
    _outlined('M70 102 L92 86 L90 118 Z', _dark),
    ..._patched(_circle(64, 134, 34), const [
      _Mark('M26 128 C28 106 46 98 60 100 C54 112 44 122 26 132 Z', fill: _orange),
    ]),
    _strokeOnly('M46 136 q6 4 12 0'),
    _strokeOnly('M70 136 q6 4 12 0'),
    const _Mark('M61 145 h6 l-3 3 z', fill: _nose, stroke: _nose, width: 1.5),
    _Mark(_circle(44, 148, 5), fill: _cheek, opacity: 0.7),
    _Mark(_circle(84, 148, 5), fill: _cheek, opacity: 0.7),
    _outlined('M94 116 C104 130 104 152 96 168 L84 164 C92 150 92 132 84 122 Z', _scarf),
    _strokeOnly('M104 74 h10 l-10 12 h10', color: _scarf),
    _strokeOnly('M122 54 h7 l-7 9 h7', color: _scarf, width: 2.5),
  ],
  YuzuPose.peek: [
    _outlined('M62 104 L64 64 L94 84 Z', _orange),
    _outlined('M138 104 L136 64 L106 84 Z', _dark),
    ..._patched(_circle(100, 122, 44), const [
      _Mark('M52 112 C56 86 82 76 100 79 C92 94 78 106 52 116 Z', fill: _orange),
      _Mark('M148 114 C146 88 126 77 106 78 C112 94 128 104 148 118 Z', fill: _dark),
    ]),
    _Mark(_ellipse(83, 124, 5, 6), fill: _line),
    _Mark(_ellipse(117, 124, 5, 6), fill: _line),
    _Mark(_circle(85, 122, 1.6), fill: _fur),
    _Mark(_circle(119, 122, 1.6), fill: _fur),
    _Mark(_circle(73, 139, 6), fill: _cheek, opacity: 0.7),
    _Mark(_circle(127, 139, 6), fill: _cheek, opacity: 0.7),
    const _Mark('M96 135 h8 l-4 4 z', fill: _nose, stroke: _nose, width: 1.5),
    _strokeOnly('M100 139 q-4 6 -9 4 M100 139 q4 6 9 4', width: 2.2),
    _outlined(_ellipse(72, 170, 16, 10), _fur),
    _outlined(_ellipse(128, 170, 16, 10), _fur),
    _strokeOnly('M66 166 v6 M72 165 v7 M78 166 v6 M122 166 v6 M128 165 v7 M134 166 v6', width: 1.6),
  ],
  YuzuPose.back: [
    _strokeOnly('M142 176 C188 178 194 128 164 116', color: _dark, width: 12),
    ..._patched(_ellipse(100, 148, 50, 44), [
      _Mark(_circle(62, 126, 36), fill: _orange),
      _Mark(_circle(142, 176, 24), fill: _dark),
    ]),
    _strokeOnly('M86 160 q14 10 28 0', width: 2, opacity: 0.35),
    // Đầu nghiêng 6° (xem `_rotated` trong painter).
    _outlined('M66 70 L66 30 L92 48 Z', _orange),
    _outlined('M134 70 L134 30 L108 48 Z', _dark),
    ..._patched(_circle(100, 84, 40), const [
      _Mark('M56 96 C54 62 74 44 100 44 C100 70 88 92 56 104 Z', fill: _orange),
      _Mark('M144 92 C146 64 128 46 106 44 C108 66 122 86 144 98 Z', fill: _dark),
    ]),
    _strokeOnly('M60 84 l-14 -2 M60 90 l-13 3 M140 84 l14 -2 M140 90 l13 3', width: 1.6, opacity: 0.7),
    _outlined('M62 116 C84 128 116 128 138 116 L140 128 C118 142 82 142 60 128 Z', _scarf),
    _outlined('M100 128 L90 158 L102 154 Z M100 128 L112 156 L100 154 Z', AppPalette.yuzuScarfShade, width: 2.4),
    _outlined(_circle(100, 130, 5.5), _scarf, width: 2.4),
  ],
  YuzuPose.cheer: [
    _strokeOnly('M138 172 C184 174 192 130 166 114', color: _dark, width: 12),
    ..._patched(_ellipse(100, 148, 48, 42), [
      _Mark(_circle(150, 152, 30), fill: _orange),
      _Mark(_circle(58, 178, 16), fill: _dark),
    ]),
    _outlined(_ellipse(84, 188, 13, 7), _fur),
    _outlined(_ellipse(116, 188, 13, 7), _fur),
    _strokeOnly('M58 132 C44 118 40 100 46 88', width: 15),
    _strokeOnly('M58 132 C44 118 40 100 46 88', color: _fur, width: 9),
    _strokeOnly('M142 132 C156 118 160 100 154 88', width: 15),
    _strokeOnly('M142 132 C156 118 160 100 154 88', color: _fur, width: 9),
    _outlined('M64 68 L66 28 L94 46 Z', _orange),
    _outlined('M136 68 L134 28 L106 46 Z', _dark),
    const _Mark('M70 58 L70 38 L84 48 Z', fill: AppPalette.yuzuInnerEar),
    ..._patched(_circle(100, 84, 42), const [
      _Mark('M54 76 C58 50 82 40 100 43 C92 58 78 70 54 80 Z', fill: _orange),
      _Mark('M146 78 C144 52 126 41 106 42 C112 58 128 68 146 82 Z', fill: _dark),
    ]),
    _strokeOnly('M77 90 q7 -8 14 0'),
    _strokeOnly('M109 90 q7 -8 14 0'),
    _Mark(_circle(74, 100, 6), fill: _cheek, opacity: 0.8),
    _Mark(_circle(126, 100, 6), fill: _cheek, opacity: 0.8),
    const _Mark('M96 96 h8 l-4 4 z', fill: _nose, stroke: _nose, width: 1.5),
    _outlined('M92 103 q8 12 16 0 z', AppPalette.yuzuMouth, width: 2.2),
    _strokeOnly('M58 92 l-14 -3 M58 98 l-14 2 M142 92 l14 -3 M142 98 l14 2', width: 1.6, opacity: 0.7),
    _outlined('M62 116 C84 128 116 128 138 116 L140 128 C118 142 82 142 60 128 Z', _scarf),
    _outlined('M118 130 L128 160 L112 158 L106 134 Z', _scarf),
    const _Mark('M30 70 l4 -10 l4 10 l10 4 l-10 4 l-4 10 l-4 -10 l-10 -4 z', fill: AppPalette.yuzuSparkle),
    const _Mark('M166 58 l3 -7 l3 7 l7 3 l-7 3 l-3 7 l-3 -7 l-7 -3 z', fill: AppPalette.yuzuSparkle),
  ],
};

/// Dáng quay lưng nghiêng đầu: các nét từ chỉ số này tới trước khăn quàng.
const _backHeadStart = 6;
const _backHeadEnd = 13;

class _YuzuPainter extends CustomPainter {
  _YuzuPainter(this.pose);

  final YuzuPose pose;

  static final Map<String, Path> _cache = {};

  static Path _path(String d) => _cache.putIfAbsent(d, () => parseSvgPath(d));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);
    final marks = _poses[pose]!;
    for (var i = 0; i < marks.length; i++) {
      final tilted = pose == YuzuPose.back && i >= _backHeadStart && i < _backHeadEnd;
      if (tilted) {
        canvas.save();
        canvas.translate(100, 84);
        canvas.rotate(-6 * 3.1415926535 / 180);
        canvas.translate(-100, -84);
      }
      _draw(canvas, marks[i]);
      if (tilted) canvas.restore();
    }
  }

  void _draw(Canvas canvas, _Mark mark) {
    final path = _path(mark.d);
    if (mark.clip != null) {
      canvas.save();
      canvas.clipPath(_path(mark.clip!));
    }
    if (mark.fill case final fill?) {
      canvas.drawPath(path, Paint()..color = fill.withValues(alpha: mark.opacity));
    }
    if (mark.stroke case final stroke?) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke.withValues(alpha: mark.opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = mark.width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (mark.clip != null) canvas.restore();
  }

  @override
  bool shouldRepaint(_YuzuPainter oldDelegate) => oldDelegate.pose != pose;
}
