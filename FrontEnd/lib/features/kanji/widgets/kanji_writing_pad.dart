import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/kanji_strokes.dart';
import '../models/stroke_matcher.dart';
import '../providers/kanji_writing_provider.dart';
import 'kanji_stroke_canvas.dart';

/// Ô luyện viết: kéo ngón tay (hoặc chuột, bút) để viết từng nét. Nhấc tay là
/// nét được chấm: đúng thì nét mẫu được "mực hoá" vào ô, sai thì nét vừa vẽ
/// đỏ lên một nhịp rồi mờ đi để viết lại.
class KanjiWritingPad extends StatefulWidget {
  const KanjiWritingPad({super.key});

  @override
  State<KanjiWritingPad> createState() => _KanjiWritingPadState();
}

class _KanjiWritingPadState extends State<KanjiWritingPad> {
  List<Offset> _points = const [];
  bool _wrong = false;
  Timer? _fade;

  @override
  void dispose() {
    _fade?.cancel();
    super.dispose();
  }

  Offset _toBox(Offset local, double side) => local * (KanjiStrokes.box / side);

  void _start(Offset local, double side) {
    _fade?.cancel();
    setState(() {
      _wrong = false;
      _points = [_toBox(local, side)];
    });
  }

  void _move(Offset local, double side) => setState(() => _points = [..._points, _toBox(local, side)]);

  void _end() {
    final provider = context.read<KanjiWritingProvider>();
    if (provider.isComplete) return;
    final verdict = provider.submit(_points);
    if (verdict == StrokeVerdict.correct || verdict == StrokeVerdict.tooShort) {
      setState(() => _points = const []);
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _wrong = true);
    _fade = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _points = const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiWritingProvider>();
    final colors = context.colors;
    final accent = colors.readable(AppColors.kanjiCoral);
    final next = provider.isComplete ? null : provider.done;

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        return Semantics(
          label: 'Ô luyện viết. Viết nét ${provider.done + 1} trên ${provider.total}',
          child: Center(
            child: SizedBox.square(
              dimension: side,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) => _start(details.localPosition, side),
                onPanUpdate: (details) => _move(details.localPosition, side),
                onPanEnd: (_) => _end(),
                child: AnimatedContainer(
                  duration: AppDurations.fast,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.xlAll,
                    border: Border.all(color: _wrong ? accent : colors.border, width: _wrong ? 2 : 1.5),
                  ),
                  child: CustomPaint(
                    painter: KanjiGridPainter(color: colors.border),
                    foregroundPainter: KanjiStrokePainter(
                      strokes: provider.strokes,
                      ink: colors.textPrimary,
                      accent: accent,
                      guide: provider.mode == WritingMode.trace ? colors.border : null,
                      inked: provider.done,
                      hint: provider.isHinting ? next : null,
                      startDot: provider.mode == WritingMode.guided || provider.isHinting ? next : null,
                      drawing: _points,
                      drawingColor: _wrong ? accent : colors.primary,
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
