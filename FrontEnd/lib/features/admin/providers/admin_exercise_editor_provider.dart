import '../../../core/state/view_state.dart';
import '../../lessons/models/lesson.dart';
import '../models/admin_exercise.dart';
import '../services/admin_service.dart';
import 'admin_screen_provider.dart';

/// Một bài tập đang soạn: bài có sẵn ([exerciseId]) hoặc bài mới (`null`).
class AdminExerciseEditorProvider extends AdminScreenProvider {
  AdminExerciseEditorProvider({this.exerciseId, AdminService? service}) : _service = service ?? AdminService();

  final String? exerciseId;
  final AdminService _service;
  ViewState<AdminExercise> _exercise = const ViewState.idle();

  bool get isNew => exerciseId == null;
  ViewState<AdminExercise> get exercise => _exercise;

  Future<void> load() async {
    final id = exerciseId;
    if (id == null) {
      _exercise = const ViewState.data(AdminExercise.blank);
      return notify();
    }
    _exercise = const ViewState.loading();
    notify();
    _exercise = await ViewState.guard(() => _service.exercise(id));
    notify();
  }

  Future<String?> save(ExerciseDraft draft) => write(
        () => exerciseId == null ? _service.createExercise(draft) : _service.updateExercise(exerciseId!, draft),
      );

  /// Bài học cho ô chọn bài trong form.
  Future<ViewState<List<Lesson>>> lessonOptions() => ViewState.guard(_service.lessonOptions);
}
