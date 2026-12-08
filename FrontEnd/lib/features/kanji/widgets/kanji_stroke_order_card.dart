import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/kanji_strokes.dart';
import 'kanji_readings_card.dart';
import 'kanji_stroke_canvas.dart';

/// Thẻ "Thứ tự nét": hoạt ảnh viết từng nét theo đúng thứ tự và hướng, thanh
/// đánh dấu nét đang viết, nút xem lại và nút mở màn luyện viết.
///
/// Chữ chưa có dữ liệu nét ([strokes] `null`) thì thẻ nói thẳng điều đó, không
/// vẽ một hình minh hoạ thay thế.
class KanjiStrokeOrderCard extends StatefulWidget {
  const KanjiStrokeOrderCard({super.key, required this.strokes, required this.onPractice});

  final KanjiStrokes? strokes;
  final VoidCallback onPractice;

  /// Thời gian vẽ mỗi nét trong hoạt ảnh.
  static const perStroke = Duration(milliseconds: 650);

  @override
  State<KanjiStrokeOrderCard> createState() => _KanjiStrokeOrderCardState();
}

class _KanjiStrokeOrderCardState extends State<KanjiStrokeOrderCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: KanjiStrokeOrderCard.perStroke * (widget.strokes?.count ?? 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Giảm chuyển động: hiện ngay chữ hoàn chỉnh, xem lại thì cũng hiện ngay.
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    if (MediaQuery.of(context).disableAnimations) return;
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strokes = widget.strokes;

    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: kanjiSectionDecoration(context),
      child: strokes == null
          ? Row(
              children: [
                Icon(Icons.gesture_rounded, color: colors.textSecondary),
                AppGap.md,
                Expanded(
                  child: Text('Chữ này chưa có dữ liệu thứ tự nét.',
                      style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
                ),
              ],
            )
          : AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final position = _controller.value * strokes.count;
                final inked = position.floor().clamp(0, strokes.count);
                final current = (inked + 1).clamp(1, strokes.count);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text('Thứ tự nét',
                              style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary)),
                        ),
                        Text('Nét $current / ${strokes.count}',
                            style: AppTypography.ui(size: 13, color: colors.textSecondary)),
                      ],
                    ),
                    AppGap.md,
                    Row(
                      children: [
                        _AnimatedBox(strokes: strokes, inked: inked, partial: position - inked),
                        const SizedBox(width: 16),
                        Expanded(child: _Controls(strokes: strokes, inked: inked, onReplay: _replay, onPractice: widget.onPractice)),
                      ],
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _AnimatedBox extends StatelessWidget {
  const _AnimatedBox({required this.strokes, required this.inked, required this.partial});

  final KanjiStrokes strokes;
  final int inked;
  final double partial;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Hoạt ảnh thứ tự ${strokes.count} nét',
      excludeSemantics: true,
      child: Container(
        width: 104,
        height: 104,
        decoration: BoxDecoration(
          color: colors.surfaceVariant,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: CustomPaint(
          painter: KanjiGridPainter(color: colors.border),
          foregroundPainter: KanjiStrokePainter(
            strokes: strokes,
            ink: colors.textPrimary,
            accent: colors.readable(AppColors.kanjiCoral),
            guide: colors.border,
            inked: inked,
            partial: partial,
          ),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.strokes, required this.inked, required this.onReplay, required this.onPractice});

  final KanjiStrokes strokes;
  final int inked;
  final VoidCallback onReplay;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Mỗi nét một vạch: đã viết là sage, đang viết là đất nung.
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < strokes.count; i++) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < inked
                          ? colors.primary
                          : i == inked
                              ? colors.readable(AppColors.kanjiCoral)
                              : colors.border,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        AppGap.md,
        FilledButton.tonalIcon(
          onPressed: onReplay,
          icon: const Icon(Icons.replay_rounded, size: 18),
          label: const Text('Xem lại'),
        ),
        AppGap.sm,
        OutlinedButton.icon(
          onPressed: onPractice,
          icon: const Icon(Icons.draw_outlined, size: 18),
          label: const Text('Luyện viết'),
        ),
      ],
    );
  }
}
