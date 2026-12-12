import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_controls.dart';

/// Lọc theo cấp độ (thanh trượt như các màn danh sách khác) và theo loại bài
/// (hàng chip cuộn ngang).
class ExerciseFilters extends StatelessWidget {
  const ExerciseFilters({
    super.key,
    required this.selectedLevel,
    required this.selectedType,
    required this.selectLevel,
    required this.selectType,
  });

  static final List<String> _levels = ['Tất cả', 'N5', 'N4', 'N3', 'N2', 'N1'];
  static final List<String> _types = ['Tất cả', 'Từ vựng', 'Ngữ pháp', 'Kanji', 'Tổng hợp'];

  final String selectedLevel;
  final String selectedType;
  final void Function(String level) selectLevel;
  final void Function(String type) selectType;

  @override
  Widget build(BuildContext context) {
    final level = selectedLevel.isEmpty ? 'Tất cả' : selectedLevel;
    final type = selectedType.isEmpty ? 'Tất cả' : selectedType;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
          child: CozySegmentTabs<String>(
            expand: true,
            semanticLabel: 'Trình độ',
            options: [for (final value in _levels) (value, value)],
            selected: level,
            onChanged: selectLevel,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
          child: Row(
            children: [
              for (final value in _types)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(value),
                    selected: type == value,
                    showCheckmark: false,
                    onSelected: (_) => selectType(value),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
