import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';

/// Thẻ lật: mặt trước là từ (kèm cách đọc), mặt sau là nghĩa. Chạm để lật.
///
/// Thẻ giấy trắng ngà, chữ mực, như một tấm thẻ học viết tay — màu để dành cho
/// nhãn mặt thẻ và gợi ý, không tô cả thẻ.
class FlashcardWidget extends StatefulWidget {
  const FlashcardWidget({
    super.key,
    required this.frontText,
    required this.backText,
    this.frontSubtext,
    this.backSubtext,
    this.onFlip,
    this.showBack = false,
  });

  final String frontText;
  final String backText;
  final String? frontSubtext;
  final String? backSubtext;
  final VoidCallback? onFlip;
  final bool showBack;

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget> with SingleTickerProviderStateMixin {
  final _focusNode = FocusNode();
  late final AnimationController _controller = AnimationController(
    duration: AppDurations.slow,
    vsync: this,
    value: widget.showBack ? 1 : 0,
  );
  late final Animation<double> _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);

  @override
  void initState() {
    super.initState();
    // Trong AnimatedSwitcher, thẻ cũ vẫn giữ tiêu điểm khi thẻ mới xuất hiện.
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    if (_controller.isAnimating) return;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_controller.value < 0.5) {
      reduceMotion ? _controller.value = 1 : _controller.forward();
    } else {
      reduceMotion ? _controller.value = 0 : _controller.reverse();
    }
    widget.onFlip?.call();
  }

  @override
  Widget build(BuildContext context) {
    // Lề nằm ngoài vùng bấm: lề ở trong thì nền tô lúc có tiêu điểm hay rê chuột
    // lòi ra thành hai mảng xám hai bên thẻ.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Semantics(
        button: true,
        hint: 'Lật thẻ',
        child: InkWell(
          focusNode: _focusNode,
          borderRadius: AppRadius.xlAll,
          onTap: _flip,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, _) {
              final angle = _animation.value * math.pi;
              final isBack = angle > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(angle),
                child: isBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _CardFace(side: 'Mặt sau', child: _back(context)),
                      )
                    : _CardFace(side: 'Mặt trước', child: _front(context)),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _front(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.frontSubtext != null)
          Text(
            widget.frontSubtext!,
            textAlign: TextAlign.center,
            style: AppTypography.japaneseReading(color: colors.textSecondary)
                .copyWith(fontSize: AppTypography.subtitle, letterSpacing: 2),
          ),
        const SizedBox(height: AppSpacing.sm),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.frontText,
            textAlign: TextAlign.center,
            style: AppTypography.japaneseDisplay(size: 64, color: colors.textPrimary).copyWith(height: 1.15),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sync_rounded, size: 16, color: colors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text('Chạm để lật',
                  style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _back(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.backText,
          textAlign: TextAlign.center,
          style: AppTypography.ui(
              size: AppTypography.headline, weight: FontWeight.w800, color: colors.textPrimary, height: 1.3),
        ),
        if (widget.backSubtext != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            decoration: BoxDecoration(color: colors.surfaceVariant, borderRadius: AppRadius.buttonAll),
            child: Text(
              widget.backSubtext!,
              textAlign: TextAlign.center,
              style: AppTypography.ui(size: AppTypography.body, color: colors.textSecondary, height: 1.5),
            ),
          ),
        ],
      ],
    );
  }
}

/// Khung chung của hai mặt thẻ: giấy trắng ngà, viền mảnh, bóng rất nhẹ, nhãn
/// mặt thẻ ở góc.
class _CardFace extends StatelessWidget {
  const _CardFace({required this.side, required this.child});

  final String side;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 400,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.textPrimary.withValues(alpha: colors.isDark ? 0.25 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            child: ExcludeSemantics(
              child: Text(side,
                  style: AppTypography.ui(
                      size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
            ),
          ),
          // Chữ phóng to (×2) thì mặt thẻ cuộn được thay vì tràn khỏi khung.
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Center(child: SingleChildScrollView(child: child)),
            ),
          ),
        ],
      ),
    );
  }
}
