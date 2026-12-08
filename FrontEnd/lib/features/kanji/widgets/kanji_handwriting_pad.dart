import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/kanji_strokes.dart';
import 'kanji_stroke_canvas.dart';

/// Ô viết tay để tìm chữ: vẽ tự do, mỗi lần nhấc tay là một nét gửi về
/// [onStroke] (toạ độ khung 109 × 109). Nét đã gửi do [strokes] vẽ lại.
class KanjiHandwritingPad extends StatefulWidget {
  const KanjiHandwritingPad({super.key, required this.strokes, required this.onStroke});

  final List<List<Offset>> strokes;
  final ValueChanged<List<Offset>> onStroke;

  @override
  State<KanjiHandwritingPad> createState() => _KanjiHandwritingPadState();
}

class _KanjiHandwritingPadState extends State<KanjiHandwritingPad> {
  List<Offset> _points = const [];

  Offset _toBox(Offset local, double side) => local * (KanjiStrokes.box / side);

  void _end() {
    final points = _points;
    setState(() => _points = const []);
    widget.onStroke(points);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        return Semantics(
          label: 'Ô viết tay. Đã viết ${widget.strokes.length} nét',
          child: Center(
            child: SizedBox.square(
              dimension: side,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) => setState(() => _points = [_toBox(details.localPosition, side)]),
                onPanUpdate: (details) => setState(() => _points = [..._points, _toBox(details.localPosition, side)]),
                onPanEnd: (_) => _end(),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.xlAll,
                    border: Border.all(color: colors.border, width: 1.5),
                  ),
                  child: CustomPaint(
                    painter: KanjiGridPainter(color: colors.border),
                    foregroundPainter: _InkPainter(
                      strokes: [...widget.strokes, if (_points.isNotEmpty) _points],
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InkPainter extends CustomPainter {
  const _InkPainter({required this.strokes, required this.color});

  final List<List<Offset>> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / KanjiStrokes.box;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final path = Path()..moveTo(stroke.first.dx * scale, stroke.first.dy * scale);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.dx * scale, point.dy * scale);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) => old.strokes != strokes || old.color != color;
}
