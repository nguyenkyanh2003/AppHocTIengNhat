import 'dart:math' as math;
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/news_reading.dart';

/// Chiều cao dòng khi bật furigana: phần dư trên chữ đủ chỗ cho dòng kana nhỏ.
const _furiganaLineHeight = 2.4;
const _plainLineHeight = 1.8;

/// Cỡ furigana so với chữ chính.
const _rubyRatio = 0.5;

/// Một đoạn văn đọc được bằng cách chạm: từ có trong từ điển gạch chân nhạt,
/// chữ Hán đứng lẻ chạm được mà không gạch, còn lại là chữ thường để xuống dòng
/// tự nhiên. Bật [furigana] thì cách đọc nằm trên phần chữ Hán của mỗi từ.
class ReadingText extends StatefulWidget {
  const ReadingText({
    super.key,
    required this.segments,
    required this.style,
    required this.furigana,
    required this.onLookup,
  });

  final List<ReadingSegment> segments;
  final TextStyle style;
  final bool furigana;

  /// Mở tấm tra cho một đoạn; xong khi tấm đóng.
  final Future<void> Function(ReadingSegment segment) onLookup;

  @override
  State<ReadingText> createState() => _ReadingTextState();
}

class _ReadingTextState extends State<ReadingText> {
  /// Đoạn đang mở tấm tra, tô nền để mắt không lạc chỗ đang đọc.
  ReadingSegment? _active;

  Future<void> _lookup(ReadingSegment segment) async {
    setState(() => _active = segment);
    await widget.onLookup(segment);
    if (mounted) setState(() => _active = null);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final furigana = widget.furigana;
    final lineStyle = style.copyWith(height: furigana ? _furiganaLineHeight : _plainLineHeight);
    return Text.rich(
      TextSpan(
        style: lineStyle,
        children: [
          for (final segment in widget.segments)
            if (segment.isLookup)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: _LookupWord(
                  segment: segment,
                  style: lineStyle,
                  furigana: furigana,
                  active: identical(segment, _active),
                  onTap: () => _lookup(segment),
                ),
              )
            else
              TextSpan(text: segment.text),
        ],
      ),
    );
  }
}

class _LookupWord extends StatelessWidget {
  const _LookupWord({
    required this.segment,
    required this.style,
    required this.furigana,
    required this.active,
    required this.onTap,
  });

  final ReadingSegment segment;
  final TextStyle style;
  final bool furigana;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final word = segment.word;
    final text = Text(
      segment.text,
      style: word == null
          ? style
          : style.copyWith(
              decoration: TextDecoration.underline,
              decorationColor: active ? colors.sand : colors.border,
              decorationThickness: 2,
            ),
    );
    final showRuby = furigana && word != null && word.hasFurigana;

    return Semantics(
      button: true,
      hint: 'Chạm để tra',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            // Từ đang mở tấm tra: nền cát nhạt như vệt bút dạ, mắt không lạc chỗ đang đọc.
            color: active ? colors.sand.withValues(alpha: dark ? 0.22 : 0.38) : null,
            borderRadius: const BorderRadius.all(Radius.circular(AppSpacing.xs)),
          ),
          child: showRuby
              ? CustomPaint(
                  foregroundPainter: _RubyPainter(
                    parts: word.ruby,
                    style: style,
                    rubyColor: colors.textSecondary,
                    scaler: MediaQuery.textScalerOf(context),
                    textDirection: Directionality.of(context),
                  ),
                  child: ExcludeSemantics(child: text),
                )
              : text,
        ),
      ),
    );
  }
}

/// Vẽ furigana trên đúng phần chữ Hán của một từ, vào khoảng trống phía trên
/// dòng (chiều cao dòng đã chừa sẵn). Từ bị ngắt xuống hai dòng thì thôi vẽ.
class _RubyPainter extends CustomPainter {
  _RubyPainter({
    required this.parts,
    required this.style,
    required this.rubyColor,
    required this.scaler,
    required this.textDirection,
  });

  final List<RubyPart> parts;
  final TextStyle style;
  final Color rubyColor;
  final TextScaler scaler;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final word = parts.map((part) => part.base).join();
    // Cùng kiểu chữ với chữ thật nên cùng hộp dòng; hộp "tight" là phần mặt
    // chữ thật, không tính khoảng dư của chiều cao dòng.
    final base = TextPainter(
      text: TextSpan(text: word, style: style),
      textScaler: scaler,
      textDirection: textDirection,
    )..layout();
    if (size.height > base.height * 1.5) {
      base.dispose();
      return;
    }

    var offset = 0;
    for (final part in parts) {
      final start = offset;
      offset += part.base.length;
      final ruby = part.ruby;
      if (ruby == null) continue;

      final boxes = base.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: offset),
        boxHeightStyle: BoxHeightStyle.tight,
      );
      if (boxes.isEmpty) continue;
      final left = boxes.first.left;
      final width = boxes.last.right - left;
      final glyphTop = boxes.first.top;

      final fontSize = (style.fontSize ?? 16) * _rubyRatio;
      var painter = _ruby(ruby, fontSize);
      // Cách đọc dài hơn chữ (承 → うけたまわ) thì thu nhỏ lại, không lấn sang từ bên cạnh.
      if (painter.width > width) {
        final shrink = math.max(0.7, width / painter.width);
        painter.dispose();
        painter = _ruby(ruby, fontSize * shrink);
      }
      painter
        ..paint(canvas, Offset(left + (width - painter.width) / 2, glyphTop - painter.height + 1))
        ..dispose();
    }
    base.dispose();
  }

  TextPainter _ruby(String text, double fontSize) => TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontSize: fontSize, height: 1.1, color: rubyColor, decoration: TextDecoration.none),
        ),
        textScaler: scaler,
        textDirection: textDirection,
      )..layout();

  @override
  bool shouldRepaint(_RubyPainter old) =>
      old.parts != parts || old.style != style || old.rubyColor != rubyColor || old.scaler != scaler;
}
