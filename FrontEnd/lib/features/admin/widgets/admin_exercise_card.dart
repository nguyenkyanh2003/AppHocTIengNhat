import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/admin_exercise.dart';
import 'admin_exercise_actions.dart';
import 'admin_exercise_table.dart';

/// Một bài tập ở khổ hẹp.
class AdminExerciseCard extends StatelessWidget {
  const AdminExerciseCard({super.key, required this.exercise});

  final AdminExercise exercise;

  @override
  Widget build(BuildContext context) {
    final definition = exercise.definition;
    final levelColor = AppTheme.getJlptLevelColor(definition.level);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => openAdminExerciseEditor(context, exercise: exercise),
        leading: CircleAvatar(
          backgroundColor: levelColor.withValues(alpha: 0.18),
          child: Text(
            definition.level,
            maxLines: 1,
            style: TextStyle(color: context.colors.readable(levelColor), fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          definition.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (exercise.lessonTitle.isNotEmpty)
              Text(exercise.lessonTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${definition.type} · ${definition.questionCount} câu · ${definition.totalAttempts} lượt làm'),
            if (!exercise.isActive) ...[
              AppGap.xs,
              const AdminExerciseStatusBadge(isActive: false),
            ],
          ],
        ),
        trailing: AdminExerciseMenu(exercise: exercise),
      ),
    );
  }
}
