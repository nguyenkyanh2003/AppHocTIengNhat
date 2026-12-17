import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../models/admin_exercise.dart';
import '../providers/admin_exercise_editor_provider.dart';
import '../services/admin_service.dart';
import '../widgets/admin_exercise_form.dart';
import '../widgets/admin_feedback.dart';

/// Soạn bài tập: bài mới ([exerciseId] `null`) hoặc sửa bài có sẵn. Lưu xong thì
/// đóng với kết quả `true` để danh sách tải lại. [service] chỉ để test truyền
/// service giả.
class AdminExerciseEditorScreen extends StatelessWidget {
  const AdminExerciseEditorScreen({super.key, this.exerciseId, this.service});

  final String? exerciseId;
  final AdminService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminExerciseEditorProvider(exerciseId: exerciseId, service: service)..load(),
      child: const _EditorView(),
    );
  }
}

class _EditorView extends StatelessWidget {
  const _EditorView();

  /// Mở thẳng bằng link thì không có trang nào để quay về.
  void _close(BuildContext context, {bool saved = false}) =>
      context.canPop() ? context.pop(saved) : context.go('/admin/exercises');

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminExerciseEditorProvider>();

    return AppScaffold(
      title: provider.isNew ? 'Thêm bài tập' : 'Sửa bài tập',
      body: AsyncView<AdminExercise>(
        state: provider.exercise,
        onRetry: provider.load,
        builder: (context, exercise) => AdminExerciseForm(
          source: exercise,
          loadLessons: provider.lessonOptions,
          onSave: provider.save,
          onSaved: () {
            showAdminMessage(ScaffoldMessenger.of(context), 'Đã lưu bài tập.');
            _close(context, saved: true);
          },
          onLeave: () => _close(context),
        ),
      ),
    );
  }
}
