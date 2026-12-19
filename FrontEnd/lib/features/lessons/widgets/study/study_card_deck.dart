import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/cozy_controls.dart';
import '../../../../shared/widgets/line_icon.dart';

/// Bộ thẻ lật của phiên học, dùng chung cho từ vựng và chữ Hán: mỗi lần một
/// thẻ trên một xấp giấy, chạm để lật.
///
/// "Đã nhớ" lưu tiến độ ngay (và chuyển sang thẻ kế), nên rời bài giữa chừng
/// vẫn giữ những thẻ đã học. Bấm nhầm thì hoàn tác ngay trên thông báo, hoặc
/// quay lại thẻ đó và bấm "Bỏ đánh dấu".
class StudyCardDeck<T> extends StatefulWidget {
  const StudyCardDeck({
    super.key,
    required this.items,
    required this.unit,
    required this.labelOf,
    required this.isLearned,
    required this.isSaving,
    required this.onMarkLearned,
    required this.onUnmarkLearned,
    required this.front,
    required this.back,
    this.onSpeak,
  });

  final List<T> items;

  /// Tên một thẻ trong câu chữ: "Từ" thành "Từ 2/6", "Từ trước".
  final String unit;

  /// Mặt chữ của thẻ trong thông báo "Đã nhớ「…」".
  final String Function(T item) labelOf;
  final bool Function(T item) isLearned;
  final bool Function(T item) isSaving;
  final Future<void> Function(T item) onMarkLearned;
  final Future<void> Function(T item) onUnmarkLearned;
  final Widget Function(T item) front;
  final Widget Function(T item) back;

  /// Có thì thẻ có nút loa tròn giữa thẻ.
  final Future<void> Function(T item)? onSpeak;

  @override
  State<StudyCardDeck<T>> createState() => _StudyCardDeckState<T>();
}

class _StudyCardDeckState<T> extends State<StudyCardDeck<T>> {
  int _index = 0;
  bool _flipped = false;

  T get _item => widget.items[_index];

  void _goTo(int index) => setState(() {
        _index = index.clamp(0, widget.items.length - 1);
        _flipped = false;
      });

  Future<void> _remember() async {
    final item = _item;
    final index = _index;
    final messenger = ScaffoldMessenger.of(context);
    await widget.onMarkLearned(item);
    if (!mounted || !widget.isLearned(item)) return;
    if (_index < widget.items.length - 1) _goTo(_index + 1);

    // Thẻ đã chuyển sang thẻ kế: hoàn tác ngay tại đây thì không phải lùi lại tìm.
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Đã nhớ「${widget.labelOf(item)}」'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () async {
            await widget.onUnmarkLearned(item);
            if (mounted) _goTo(index);
          },
        ),
      ));
  }

  /// Thẻ cao 340; máy thấp (trình duyệt còn thanh địa chỉ) thì thấp lại để hàng
  /// nút "Đã nhớ" dưới thẻ không bị cắt mất nửa.
  static double _cardMinHeight(BuildContext context) => (MediaQuery.sizeOf(context).height * 0.46).clamp(240, 340);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final item = _item;
    final learned = widget.isLearned(item);
    final learnedCount = widget.items.where(widget.isLearned).length;
    final unit = widget.unit;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('$unit ${_index + 1}/${widget.items.length}',
                style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
            const Spacer(),
            Text('Đã nhớ $learnedCount/${widget.items.length}',
                style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.readable(colors.ok))),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _DeckProgress(
          unit: unit,
          current: _index,
          learned: [for (final item in widget.items) widget.isLearned(item)],
        ),
        const SizedBox(height: 18),
        _PaperStack(
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => setState(() => _flipped = !_flipped),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: _cardMinHeight(context)),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 40, 22, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedSwitcher(
                            duration: reduceMotion ? Duration.zero : AppDurations.normal,
                            child: KeyedSubtree(
                              key: ValueKey(_flipped),
                              child: _flipped ? widget.back(item) : widget.front(item),
                            ),
                          ),
                          if (widget.onSpeak != null) ...[
                            const SizedBox(height: 18),
                            Center(child: _SpeakDisc(onPressed: () => widget.onSpeak!(item))),
                          ],
                        ],
                      ),
                    ),
                    if (learned)
                      Positioned(
                        top: 14,
                        left: 14,
                        child: _LearnedMark(color: colors.readable(colors.ok)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            CozySquareButton(
              icon: CozyIcon.back,
              tooltip: '$unit trước',
              onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: learned
                  ? CozyOutlineButton(
                      label: 'Bỏ đánh dấu đã nhớ',
                      leadingIcon: CozyIcon.undo,
                      height: 56,
                      onPressed: widget.isSaving(item) ? null : () => widget.onUnmarkLearned(item),
                    )
                  : CozyPrimaryButton(
                      label: 'Đã nhớ',
                      leadingIcon: CozyIcon.check,
                      height: 56,
                      busy: widget.isSaving(item),
                      onPressed: _remember,
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            CozySquareButton(
              icon: CozyIcon.chevronRight,
              tooltip: '$unit sau',
              onPressed: _index < widget.items.length - 1 ? () => _goTo(_index + 1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// Hai tờ giấy lót ló ra dưới thẻ, cho cảm giác một xấp thẻ thật.
class _PaperStack extends StatelessWidget {
  const _PaperStack({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget sheet(double inset, double bottom) => Positioned(
          left: inset,
          right: inset,
          top: 24,
          bottom: bottom,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: colors.border),
            ),
          ),
        );
    return Stack(
      children: [
        sheet(16, 0),
        sheet(8, 6),
        Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
      ],
    );
  }
}

/// Nút loa tròn 60 giữa thẻ.
class _SpeakDisc extends StatelessWidget {
  const _SpeakDisc({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: 'Nghe phát âm',
      child: Material(
        color: colors.surfaceVariant,
        shape: CircleBorder(side: BorderSide(color: colors.border, width: 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 60,
            child: Center(child: LineIcon(CozyIcon.speaker, size: 26, color: colors.primary)),
          ),
        ),
      ),
    );
  }
}

/// Dấu "Đã nhớ" ở góc thẻ.
class _LearnedMark extends StatelessWidget {
  const _LearnedMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
        decoration: BoxDecoration(color: context.colors.tint, borderRadius: AppRadius.pillAll),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LineIcon(CozyIcon.check, size: 14, strokeWidth: 2.4, color: color),
            const SizedBox(width: AppSpacing.xs),
            Text('Đã nhớ', style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: color)),
          ],
        ),
      );
}

/// Mỗi đoạn là một thẻ: thẻ đã nhớ màu sage, thẻ đang xem màu cát, thẻ đã lướt
/// qua mà chưa nhớ màu nhạt — một thanh cho biết cả đang ở đâu lẫn đã nhớ
/// những thẻ nào.
class _DeckProgress extends StatelessWidget {
  const _DeckProgress({required this.unit, required this.current, required this.learned});

  final String unit;
  final int current;
  final List<bool> learned;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final learnedCount = learned.where((value) => value).length;
    return Semantics(
      label: '$unit ${current + 1} trên ${learned.length}, đã nhớ $learnedCount',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var index = 0; index < learned.length; index++) ...[
              if (index > 0) const SizedBox(width: 2),
              Expanded(
                child: AnimatedContainer(
                  key: ValueKey('card-progress-$index'),
                  duration: AppDurations.fast,
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: learned[index]
                        ? AppColors.progress
                        : index == current
                            ? colors.sand
                            : index < current
                                ? colors.faint
                                : colors.border,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
