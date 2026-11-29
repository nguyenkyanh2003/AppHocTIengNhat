import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';

/// Nét mặt của Yuzu.
enum YuzuMood {
  /// Mắt cười híp, vẫy tay chào — lời chào ở Trang chủ.
  happy,

  /// Mắt tròn mở to, không vẫy — chờ, gợi ý, màn trống.
  curious,
}

/// Yuzu (ゆず) — mèo tam thể của app: thân trắng kem, đốm đất nung và nâu sẫm,
/// khăn sage.
///
/// Vẽ bằng code thay vì ảnh để nét luôn sắc ở mọi cỡ và không thêm tài nguyên
/// tải về. Màu nhân vật cố định ở cả hai chế độ sáng / tối như một hình minh
/// hoạ; viền mực đậm giữ nhân vật tách khỏi nền tối.
class YuzuMascot extends StatelessWidget {
  const YuzuMascot({
    super.key,
    this.mood = YuzuMood.happy,
    this.size = 120,
    required this.semanticLabel,
  });

  final YuzuMood mood;

  /// Bề ngang; chiều cao theo tỉ lệ khung vẽ 140 × 130.
  final double size;

  /// Mô tả cho trình đọc màn hình, ví dụ "Mèo Yuzu đang vẫy chào".
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: semanticLabel,
        child: CustomPaint(
          size: Size(size, size * _YuzuPainter.height / _YuzuPainter.width),
          painter: _YuzuPainter(mood),
        ),
      );
}

class _YuzuPainter extends CustomPainter {
  _YuzuPainter(this.mood);

  final YuzuMood mood;

  static const double width = 140;
  static const double height = 130;

  static const _ink = AppColors.ink;
  static const _fur = AppPalette.yuzuFur;
  static const _dark = AppPalette.yuzuPatchDark;
  static const _terracotta = AppColors.streak;
  static const _scarf = AppPalette.sage;
  static const _innerEar = AppPalette.dustyRose;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / width, size.height / height);

    Paint fill(Color color) => Paint()..color = color;
    final outline = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    void shape(Path path, Color color) {
      canvas.drawPath(path, fill(color));
      canvas.drawPath(path, outline);
    }

    // Đuôi: viền mực rồi lõi đất nung, cong lên sau lưng.
    final tail = Path()
      ..moveTo(100, 116)
      ..cubicTo(124, 112, 130, 90, 116, 80);
    canvas.drawPath(
        tail,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round);
    canvas.drawPath(
        tail,
        Paint()
          ..color = _terracotta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round);

    // Thân và đốm lưng.
    shape(
      Path()
        ..moveTo(38, 126)
        ..cubicTo(34, 100, 46, 86, 70, 86)
        ..cubicTo(94, 86, 106, 100, 102, 126)
        ..close(),
      _fur,
    );
    canvas.drawOval(Rect.fromCenter(center: const Offset(88, 110), width: 20, height: 18), fill(_terracotta));

    // Tai: trái nâu sẫm, phải trắng kem, lòng tai hồng phấn.
    shape(Path()..addPolygon(const [Offset(36, 44), Offset(38, 14), Offset(60, 30)], true), _dark);
    canvas.drawPath(
        Path()..addPolygon(const [Offset(41, 37), Offset(42, 22), Offset(53, 31)], true), fill(_innerEar));
    shape(Path()..addPolygon(const [Offset(104, 44), Offset(102, 14), Offset(80, 30)], true), _fur);
    canvas.drawPath(
        Path()..addPolygon(const [Offset(99, 37), Offset(98, 22), Offset(87, 31)], true), fill(_innerEar));

    // Đầu, hai đốm tam thể cắt theo đường viền đầu.
    final head = Rect.fromCenter(center: const Offset(70, 58), width: 80, height: 68);
    canvas.drawOval(head, fill(_fur));
    canvas.save();
    canvas.clipPath(Path()..addOval(head));
    canvas.drawOval(Rect.fromCenter(center: const Offset(42, 38), width: 40, height: 32), fill(_dark));
    canvas.drawOval(Rect.fromCenter(center: const Offset(100, 44), width: 32, height: 28), fill(_terracotta));
    canvas.restore();
    canvas.drawOval(head, outline);

    _paintFace(canvas);

    // Khăn sage quấn cổ, một vạt buông xuống.
    shape(
      Path()
        ..moveTo(40, 86)
        ..quadraticBezierTo(70, 100, 100, 86)
        ..lineTo(101, 95)
        ..quadraticBezierTo(70, 110, 39, 95)
        ..close(),
      _scarf,
    );
    shape(Path()..addPolygon(const [Offset(82, 98), Offset(87, 121), Offset(98, 117), Offset(92, 96)], true), _scarf);

    if (mood == YuzuMood.happy) {
      // Chân trước giơ lên vẫy.
      final paw = Path()
        ..moveTo(32, 102)
        ..cubicTo(22, 94, 20, 80, 26, 74)
        ..cubicTo(32, 70, 39, 76, 39, 86);
      canvas.drawPath(paw, fill(_fur));
      canvas.drawPath(paw, outline);
    }
  }

  void _paintFace(Canvas canvas) {
    final eye = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    switch (mood) {
      case YuzuMood.happy:
        canvas.drawPath(
            Path()
              ..moveTo(50, 60)
              ..quadraticBezierTo(56, 53, 62, 60),
            eye);
        canvas.drawPath(
            Path()
              ..moveTo(78, 60)
              ..quadraticBezierTo(84, 53, 90, 60),
            eye);
      case YuzuMood.curious:
        canvas.drawCircle(const Offset(56, 59), 3.6, Paint()..color = _ink);
        canvas.drawCircle(const Offset(84, 59), 3.6, Paint()..color = _ink);
    }

    final cheek = Paint()..color = AppPalette.yuzuCheek.withValues(alpha: 0.7);
    canvas.drawCircle(const Offset(47, 70), 5, cheek);
    canvas.drawCircle(const Offset(93, 70), 5, cheek);

    canvas.drawPath(Path()..addPolygon(const [Offset(66, 66), Offset(74, 66), Offset(70, 71)], true),
        Paint()..color = _terracotta);
    canvas.drawPath(
        Path()
          ..moveTo(70, 71)
          ..quadraticBezierTo(70, 76, 65, 76)
          ..moveTo(70, 71)
          ..quadraticBezierTo(70, 76, 75, 76),
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_YuzuPainter oldDelegate) => oldDelegate.mood != mood;
}
