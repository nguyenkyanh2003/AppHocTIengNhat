import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

/// Các lựa chọn của một câu thi.
///
/// Lựa chọn ngắn (cách đọc kana, một từ) xếp hai cột như đề giấy, để một màn
/// hình thấy được ba bốn câu thay vì hai. Lựa chọn dài, màn hẹp hoặc chữ phóng
/// to thì về một cột cho chữ không bị chen.
class JlptChoices extends StatelessWidget {
  const JlptChoices({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelect,
    this.correct,
  });

  final List<String> choices;
  final int? selected;

  /// `null` khi bài đã chốt (hết giờ, đang nộp, đã nộp): lựa chọn chỉ còn để xem.
  final ValueChanged<int>? onSelect;

  /// Đáp án đúng, có khi đang xem lại sau khi nộp.
  final int? correct;

  static const _shortChoice = 8;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(builder: (context, constraints) {
      final tiles = [
        for (var i = 0; i < choices.length; i++)
          _ChoiceTile(
            label: choices[i],
            selected: selected == i,
            correct: correct == null ? null : correct == i,
            onTap: onSelect == null ? null : () => onSelect!(i),
          ),
      ];
      final twoColumns = choices.length > 1 &&
          scale <= 1.3 &&
          constraints.maxWidth >= 280 &&
          choices.every((choice) => choice.characters.length <= _shortChoice);
      if (!twoColumns) return Column(children: tiles);
      return Column(children: [
        for (var row = 0; row < tiles.length; row += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tiles[row]),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: row + 1 < tiles.length ? tiles[row + 1] : const SizedBox.shrink()),
            ],
          ),
      ]);
    });
  }
}

/// Một lựa chọn: vòng chọn và chữ, cao ít nhất 48 cho dễ chạm.
///
/// Khi xem lại sau khi nộp: đáp án đúng tô xanh có dấu tích, lựa chọn sai của
/// người thi tô đỏ có dấu chéo.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.label, required this.selected, required this.correct, required this.onTap});

  final String label;
  final bool selected;

  /// `null` khi chưa nộp; đã nộp thì cho biết đây có phải đáp án đúng.
  final bool? correct;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reviewing = correct != null;
    final right = correct ?? false;
    final wrongPick = reviewing && selected && !right;
    final Color? fill = right
        ? AppColors.success.withValues(alpha: 0.14)
        : (wrongPick ? AppColors.error.withValues(alpha: 0.12) : (selected ? colors.tint : null));
    final IconData icon = !reviewing
        ? (selected ? Icons.radio_button_checked : Icons.radio_button_unchecked)
        : (right ? Icons.check_circle_outline : (wrongPick ? Icons.cancel_outlined : Icons.radio_button_unchecked));
    final Color iconColor = !reviewing
        ? (selected ? colors.primary : colors.textSecondary)
        : (right ? colors.readable(AppColors.success) : (wrongPick ? colors.error : colors.textSecondary));

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: onTap != null,
        label: reviewing ? '$label${right ? ', đáp án đúng' : (wrongPick ? ', bạn chọn sai' : '')}' : label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: fill ?? Colors.transparent,
          borderRadius: AppRadius.smAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.smAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Icon(icon, size: 22, color: iconColor),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
