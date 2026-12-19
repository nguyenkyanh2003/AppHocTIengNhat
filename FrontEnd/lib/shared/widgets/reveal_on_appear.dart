import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../app/theme/app_tokens.dart';

/// Cuộn khung chứa nó để [child] vào tầm nhìn khi [child] **mới xuất hiện**.
///
/// Trên điện thoại, chấm xong một câu thì lời giải hiện dưới bốn đáp án, nằm
/// khuất sau mép màn: người học thấy đúng/sai mà không biết có lời giải. Chỉ
/// cuộn khi khung đã nằm sẵn trên màn từ trước; mở lại một câu đã trả lời thì
/// để nguyên ở đầu câu, nếu không người học mất đề.
class RevealOnAppear extends StatefulWidget {
  const RevealOnAppear({super.key, required this.child});

  final Widget child;

  @override
  State<RevealOnAppear> createState() => _RevealOnAppearState();
}

class _RevealOnAppearState extends State<RevealOnAppear> {
  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checked) return;
    _checked = true;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null || !position.hasContentDimensions) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal(position);
    });
  }

  void _reveal(ScrollPosition position) {
    final box = context.findRenderObject();
    if (box == null || !box.attached || !position.hasPixels) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;

    final bottom = viewport.getOffsetToReveal(box, 1).offset + AppSpacing.md;
    if (bottom <= position.pixels) return;
    // Cao hơn khung thì dừng ở đầu lời giải, đừng cuộn quá mất phần mở đầu.
    final target = math.min(bottom, viewport.getOffsetToReveal(box, 0).offset);
    position.animateTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: MediaQuery.disableAnimationsOf(context) ? const Duration(milliseconds: 1) : AppDurations.normal,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
