import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/adaptive_table.dart';
import '../models/admin_exercise.dart';
import 'admin_badge.dart';
import 'admin_exercise_actions.dart';

/// Nhãn đang hiện / đang ẩn của một bài tập.
class AdminExerciseStatusBadge extends StatelessWidget {
  const AdminExerciseStatusBadge({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) => isActive
      ? const AdminBadge(label: 'Đang hiện', color: AppColors.success)
      : const AdminBadge(label: 'Đang ẩn', color: AppColors.neutral);
}

/// Cột bảng bài tập trên vùng rộng; cùng dữ liệu với thẻ ở màn hẹp.
List<AdaptiveColumn<AdminExercise>> adminExerciseColumns() => [
      _text('Tên bài tập', (exercise) => exercise.definition.title, minWidth: 220),
      _text('Bài học', (exercise) => exercise.lessonTitle, minWidth: 180),
      _text('Loại', (exercise) => exercise.definition.type, width: 100),
      _text('Cấp độ', (exercise) => exercise.definition.level, width: 80),
      _text('Số câu', (exercise) => '${exercise.definition.questionCount}', width: 76),
      _text('Lượt làm', (exercise) => '${exercise.definition.totalAttempts}', width: 88),
      AdaptiveColumn(
        label: 'Trạng thái',
        width: 120,
        cell: (context, exercise) => Align(
          alignment: Alignment.centerLeft,
          child: AdminExerciseStatusBadge(isActive: exercise.isActive),
        ),
      ),
      AdaptiveColumn(
        label: 'Thao tác',
        width: 72,
        alignEnd: true,
        cell: (context, exercise) => AdminExerciseMenu(exercise: exercise),
      ),
    ];

AdaptiveColumn<AdminExercise> _text(
  String label,
  String Function(AdminExercise exercise) value, {
  double? width,
  double minWidth = 140,
}) =>
    AdaptiveColumn(
      label: label,
      width: width,
      minWidth: minWidth,
      cell: (context, exercise) => Text(value(exercise), maxLines: 1, overflow: TextOverflow.ellipsis),
    );
