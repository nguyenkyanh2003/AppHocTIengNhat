import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../lessons/models/lesson_level.dart';

/// Chọn trình độ JLPT khi đăng ký.
///
/// API đăng ký đã nhận `level` từ trước, nhưng màn đăng ký không hỏi, nên mọi
/// người học mới đều vào app với trình độ trống: Trang chủ và màn Bài học phải
/// đoán, và cùng đoán ra N5. Hỏi một câu ở đây là đủ để người học N3 không phải
/// lội qua bài N5 trước khi tự tìm ra chỗ sửa trong hồ sơ.
///
/// Trên cùng là kệ năm cuốn sách cao và dày dần từ N5 tới N1 (sách khó thì
/// dày), cuốn đang chọn nhô lên và tô sage; bên dưới là năm hàng kiểu radio có
/// tên gọi và một câu mô tả mình đang ở đâu. Có sẵn N5 nên không ai bị chặn.
class LevelChoiceField extends StatelessWidget {
  const LevelChoiceField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  static const about = {
    'N5': ('Mới bắt đầu', 'Chưa biết gì, hoặc mới thuộc bảng chữ cái'),
    'N4': ('Sơ cấp', 'Đọc được câu đơn giản, biết vài trăm chữ Hán'),
    'N3': ('Trung cấp', 'Hiểu hội thoại thường ngày nói chậm'),
    'N2': ('Trung cao cấp', 'Đọc được báo, theo được tin tức'),
    'N1': ('Nâng cao', 'Đọc hiểu văn bản khó, gần như người bản xứ'),
  };

  void _pick(String level) {
    if (level != value) onChanged(level);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Shelf(selected: value, onPick: _pick),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          container: true,
          label: 'Trình độ hiện tại',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, level) in kJlptLevels.indexed) ...[
                if (index > 0) const SizedBox(height: 6),
                _LevelRow(
                  level: level,
                  about: about[level],
                  selected: level == value,
                  onTap: () => _pick(level),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Kệ sách: hình minh hoạ chạm được, nhưng trình đọc màn hình đã có các hàng
/// radio bên dưới nên bỏ qua.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.selected, required this.onPick});

  final String selected;
  final ValueChanged<String> onPick;

  static const _tilts = [-2.0, 0.0, 1.5, 0.0, -1.0];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: SizedBox(
        height: 168,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Kệ rộng ~300: màn hẹp thì thu nhỏ cả dãy sách thay vì tràn.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (index, level) in kJlptLevels.indexed) ...[
                    if (index > 0) const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => onPick(level),
                      child: _Book(
                        label: level,
                        width: 40.0 + index * 7,
                        height: 96.0 + index * 14,
                        tilt: _tilts[index],
                        selected: level == selected,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(color: colors.sand, borderRadius: BorderRadius.circular(3)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Book extends StatelessWidget {
  const _Book({
    required this.label,
    required this.width,
    required this.height,
    required this.tilt,
    required this.selected,
  });

  final String label;
  final double width;
  final double height;
  final double tilt;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = selected ? colors.onAction : colors.textPrimary;
    Widget band() => Container(
          width: width * 0.6,
          height: 2,
          decoration: BoxDecoration(color: ink.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(2)),
        );

    return AnimatedSlide(
      duration: AppDurations.normal,
      curve: Curves.easeOutBack,
      offset: Offset(0, selected ? -10 / height : 0),
      child: AnimatedRotation(
        duration: AppDurations.normal,
        curve: Curves.easeOutBack,
        turns: (selected ? 0 : tilt) / 360,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          width: width,
          height: height,
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
          decoration: BoxDecoration(
            color: selected ? colors.action : colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(2)),
            border: Border.all(color: selected ? colors.action : colors.border, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              band(),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    // Chữ gáy sách xoay dọc như sách thật.
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: Text(label, style: AppTypography.ui(size: 15, weight: FontWeight.w900, color: ink)),
                    ),
                  ),
                ),
              ),
              band(),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({
    required this.level,
    required this.about,
    required this.selected,
    required this.onTap,
  });

  final String level;
  final (String, String)? about;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(14);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        decoration: BoxDecoration(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: radius,
          border: Border.all(color: selected ? colors.primary : colors.border, width: 1.5),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    // Nút tròn kiểu radio.
                    ExcludeSemantics(
                      child: AnimatedContainer(
                        duration: AppDurations.fast,
                        width: 20,
                        height: 20,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: selected ? colors.primary : colors.textSecondary, width: 2),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? colors.primary : Colors.transparent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 30),
                      child: Text(level,
                          style: AppTypography.ui(size: 16, weight: FontWeight.w900, color: colors.textPrimary)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (about case (final name, _))
                            Text(name,
                                style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.textPrimary)),
                          if (about case (_, final description))
                            Text(description,
                                style: AppTypography.ui(
                                    size: 12, weight: FontWeight.w600, color: colors.textSecondary, height: 1.35)),
                        ],
                      ),
                    ),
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
