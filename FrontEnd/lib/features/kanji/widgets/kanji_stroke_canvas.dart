import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/kanji_strokes.dart';

/// Hai đường kẻ đứt chữ thập giữa ô, như ô vở luyện viết chữ Hán.
class KanjiGridPainter extends CustomPainter {
  const KanjiGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const dash = 5.0;
    final inset = size.shortestSide * 0.07;
    for (var y = inset; y < size.height - inset; y += dash * 2) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + dash), paint);
    }
    for (var x = inset; x < size.width - inset; x += dash * 2) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + dash, size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(KanjiGridPainter old) => old.color != color;
}

/// Vẽ các nét của một chữ trong ô vuông, theo khung 109 × 109 của KanjiVG.
///
/// Dùng chung cho hoạt ảnh thứ tự nét và ô luyện viết:
/// - [guide]: mọi nét vẽ mờ làm chữ mẫu (chế độ tô).
/// - [inked]: số nét đầu đã viết xong, vẽ bằng mực.
/// - [partial]: phần đã vẽ (0–1) của nét kế tiếp sau [inked] — hoạt ảnh.
/// - [hint]: nét đang gợi ý, vẽ bằng màu nhấn; [startDot] chấm điểm đặt bút
///   của nét đó.
/// - [drawing]: nét người học đang kéo tay.
class KanjiStrokePainter extends CustomPainter {
  KanjiStrokePainter({
    required this.strokes,
    required this.ink,
    required this.accent,
    this.guide,
    this.inked = 0,
    this.partial = 0,
    this.hint,
    this.startDot,
    this.drawing = const [],
    this.drawingColor,
  });

  final KanjiStrokes strokes;
  final Color ink;
  final Color accent;
  final Color? guide;
  final int inked;
  final double partial;
  final int? hint;
  final int? startDot;
  final List<Offset> drawing;
  final Color? drawingColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / KanjiStrokes.box;
    canvas.save();
    canvas.scale(scale);

    Paint pen(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const width = 4.2;
    if (guide case final color?) {
      for (final path in strokes.paths) {
        canvas.drawPath(path, pen(color, width));
      }
    }
    for (var i = 0; i < inked && i < strokes.count; i++) {
      canvas.drawPath(strokes.paths[i], pen(ink, width));
    }
    if (partial > 0 && inked < strokes.count) {
      canvas.drawPath(_prefix(strokes.paths[inked], partial), pen(ink, width));
    }
    if (hint case final index? when index < strokes.count) {
      canvas.drawPath(strokes.paths[index], pen(accent.withValues(alpha: 0.85), width));
    }
    if (startDot case final index? when index < strokes.count) {
      canvas.drawCircle(strokes.points[index].first, 3.2, Paint()..color = accent);
    }
    if (drawing.length > 1) {
      final path = Path()..moveTo(drawing.first.dx, drawing.first.dy);
      for (final point in drawing.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, pen(drawingColor ?? ink, width));
    }
    canvas.restore();
  }

  /// Phần đầu [fraction] (0–1) của [path] theo chiều dài, đúng hướng viết.
  static Path _prefix(Path path, double fraction) {
    final result = Path();
    final metrics = path.computeMetrics().toList();
    var remaining = metrics.fold<double>(0, (sum, metric) => sum + metric.length) * fraction;
    for (final PathMetric metric in metrics) {
      if (remaining <= 0) break;
      result.addPath(metric.extractPath(0, remaining.clamp(0, metric.length)), Offset.zero);
      remaining -= metric.length;
    }
    return result;
  }

  @override
  bool shouldRepaint(KanjiStrokePainter old) =>
      old.strokes != strokes ||
      old.inked != inked ||
      old.partial != partial ||
      old.hint != hint ||
      old.startDot != startDot ||
      old.drawing != drawing ||
      old.drawing.length != drawing.length ||
      old.guide != guide ||
      old.ink != ink ||
      old.accent != accent ||
      old.drawingColor != drawingColor;
}
