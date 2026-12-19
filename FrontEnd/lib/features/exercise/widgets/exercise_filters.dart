import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../models/exercise.dart';

/// Lọc theo cấp độ (thanh trượt như các màn danh sách khác) và theo loại bài
/// (hàng chip cuộn ngang). Chỉ hiện lựa chọn có bài trong [exercises]: nút lọc
/// bấm vào luôn ra màn trống thì không nên có mặt.
class ExerciseFilters extends StatelessWidget {
  const ExerciseFilters({
    super.key,
    required this.exercises,
    required this.selectedLevel,
    required this.selectedType,
    required this.selectLevel,
    required this.selectType,
  });

  static const _all = 'Tất cả';
  static const _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];
  static const _types = ['Từ vựng', 'Ngữ pháp', 'Kanji', 'Tổng hợp'];

  final List<Exercise> exercises;
  final String selectedLevel;
  final String selectedType;
  final void Function(String level) selectLevel;
  final void Function(String type) selectType;

  @override
  Widget build(BuildContext context) {
    final levels = _levels.where((level) => exercises.any((exercise) => exercise.level == level)).toList();
    final types = _types.where((type) => exercises.any((exercise) => exercise.type == type)).toList();
    return Column(
      children: [
        // Một cấp, một loại (bài tập của riêng một bài học) thì không có gì để lọc.
        if (levels.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            child: CozySegmentTabs<String>(
              expand: true,
              semanticLabel: 'Trình độ',
              options: [for (final value in [_all, ...levels]) (value, value)],
              selected: selectedLevel,
              onChanged: selectLevel,
            ),
          ),
        if (types.length > 1)
          SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
              child: Row(
                children: [
                  for (final value in [_all, ...types])
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(value),
                        selected: selectedType == value,
                        showCheckmark: false,
                        onSelected: (_) => selectType(value),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
