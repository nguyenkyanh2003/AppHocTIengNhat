import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/admin_exercise.dart';
import '../providers/admin_exercises_provider.dart';
import 'admin_feedback.dart';

// Mọi hàm dưới đây nhận `context` của màn quản lý bài tập, tức nằm dưới
// [AdminExercisesProvider].

/// Mở trang soạn bài tập; lưu xong thì danh sách tải lại, giữ bộ lọc đang chọn.
Future<void> openAdminExerciseEditor(BuildContext context, {AdminExercise? exercise}) async {
  final exercises = context.read<AdminExercisesProvider>();
  final saved = await context.push<bool>('/admin/exercises/${exercise?.id ?? 'new'}');
  if (saved ?? false) await exercises.load(keepCurrent: true);
}

/// Ẩn hoặc hiện một bài với người học. Bật lại được nên không hỏi.
Future<void> toggleAdminExercise(BuildContext context, AdminExercise exercise) => runAdminWrite(
      context,
      () => context.read<AdminExercisesProvider>().setActive(exercise, !exercise.isActive),
      done: exercise.isActive ? 'Đã ẩn bài tập.' : 'Đã hiện bài tập với người học.',
    );

Future<void> confirmDeleteAdminExercise(BuildContext context, AdminExercise exercise) async {
  final exercises = context.read<AdminExercisesProvider>();
  final confirmed = await confirmAdminAction(
    context,
    title: 'Xoá bài tập?',
    message: '"${exercise.definition.title}" cùng ${exercise.definition.questionCount} câu hỏi bị xoá vĩnh viễn. '
        'Bài đã có người nộp thì không xoá được, hãy ẩn bài.',
    confirmLabel: 'Xoá',
    danger: true,
  );
  if (!confirmed || !context.mounted) return;
  await runAdminWrite(context, () => exercises.delete(exercise), done: 'Đã xoá bài tập.');
}

/// Menu thao tác của một bài tập, dùng chung cho thẻ và bảng.
class AdminExerciseMenu extends StatelessWidget {
  const AdminExerciseMenu({super.key, required this.exercise});

  final AdminExercise exercise;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Thao tác',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => openAdminExerciseEditor(context, exercise: exercise),
          child: const Text('Sửa'),
        ),
        PopupMenuItem(
          value: () => toggleAdminExercise(context, exercise),
          child: Text(exercise.isActive ? 'Ẩn với người học' : 'Hiện với người học'),
        ),
        PopupMenuItem(
          value: () => confirmDeleteAdminExercise(context, exercise),
          child: Text('Xoá', style: TextStyle(color: context.colors.error)),
        ),
      ],
    );
  }
}
