import 'dart:math' as math;
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/listening.dart';

/// Chiều cao dòng khi có furigana: phần dư phía trên chữ đủ chỗ cho dòng kana nhỏ.
const _rubyLineHeight = 2.2;
const _plainLineHeight = 1.6;
const _rubyRatio = 0.5;

/// Câu tiếng Nhật có furigana trên chữ Hán: markup `{魚|さかな}` từ lời thoại
/// いろどり. Phần kana là `TextSpan` thường nên xuống dòng tự nhiên; mỗi chữ
/// Hán kèm cách đọc là một khối, furigana vẽ vào khoảng dư phía trên dòng.
class ListeningRubyText extends StatelessWidget {
  const ListeningRubyText(this.markup, {super.key, this.color, this.size = 17});

  final String markup;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = rubyParts(markup);
    final plain = parts.map((part) => part.base).join();
    final hasRuby = parts.any((part) => part.reading != null);
    final style = AppTypography.japaneseBody(color: color ?? context.colors.textPrimary)
        .copyWith(fontSize: size, height: hasRuby ? _rubyLineHeight : _plainLineHeight);
    if (!hasRuby) return Text(plain, style: style);

    return Semantics(
      label: plain,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            for (final part in parts)
              if (part.reading case final reading?)
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: CustomPaint(
                    foregroundPainter: _RubyPainter(
                      base: part.base,
                      reading: reading,
                      style: style,
                      color: context.colors.textSecondary,
                      scaler: MediaQuery.textScalerOf(context),
                      textDirection: Directionality.of(context),
                    ),
                    child: Text(part.base, style: style),
                  ),
                )
              else
                TextSpan(text: part.base),
          ],
        ),
      ),
    );
  }
}

class _RubyPainter extends CustomPainter {
  _RubyPainter({
    required this.base,
    required this.reading,
    required this.style,
    required this.color,
    required this.scaler,
    required this.textDirection,
  });

  final String base;
  final String reading;
  final TextStyle style;
  final Color color;
  final TextScaler scaler;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    // Cùng kiểu chữ với chữ thật nên cùng hộp dòng; hộp "tight" là mặt chữ thật.
    final word = TextPainter(text: TextSpan(text: base, style: style), textScaler: scaler, textDirection: textDirection)
      ..layout();
    final boxes = word.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: base.length),
      boxHeightStyle: BoxHeightStyle.tight,
    );
    word.dispose();
    if (boxes.isEmpty) return;
    final glyphTop = boxes.first.top;
    final width = size.width;

    final fontSize = (style.fontSize ?? 16) * _rubyRatio;
    var painter = _reading(fontSize);
    // Cách đọc dài hơn chữ (緊急地震速報) thì thu nhỏ lại, không lấn sang chữ bên cạnh quá nhiều.
    if (painter.width > width) {
      final shrink = math.max(0.65, width / painter.width);
      painter.dispose();
      painter = _reading(fontSize * shrink);
    }
    painter
      ..paint(canvas, Offset((width - painter.width) / 2, glyphTop - painter.height + 1))
      ..dispose();
  }

  TextPainter _reading(double fontSize) => TextPainter(
        text: TextSpan(text: reading, style: style.copyWith(fontSize: fontSize, height: 1, color: color)),
        textScaler: scaler,
        textDirection: textDirection,
        maxLines: 1,
      )..layout();

  @override
  bool shouldRepaint(_RubyPainter old) =>
      old.base != base || old.reading != reading || old.style != style || old.color != color || old.scaler != scaler;
}
