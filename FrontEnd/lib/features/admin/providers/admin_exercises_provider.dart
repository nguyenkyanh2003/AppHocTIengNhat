import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../models/admin_exercise.dart';
import '../services/admin_service.dart';
import 'admin_screen_provider.dart';

/// Danh sách bài tập (tìm và lọc phía server, tải thêm theo trang) cùng thao tác
/// ẩn/hiện và xoá. Soạn câu hỏi nằm ở `AdminExerciseEditorProvider`.
class AdminExercisesProvider extends AdminScreenProvider {
  AdminExercisesProvider({AdminService? service}) : _service = service ?? AdminService();

  final AdminService _service;
  late final _exercises = PagedList<AdminExercise>(onChanged: notify);
  AdminExerciseFilter _filter = AdminExerciseFilter.all;
  String? _search;
  String? _level;
  String? _type;

  ViewState<List<AdminExercise>> get exercises => _exercises.state;
  bool get hasMore => _exercises.hasMore;
  bool get isLoadingMore => _exercises.isLoadingMore;
  String? get loadMoreError => _exercises.loadMoreError;
  bool get isRefreshing => _exercises.isRefreshing;

  /// Số bài khớp bộ lọc trong cả kho.
  int get total => _exercises.total;
  AdminExerciseFilter get filter => _filter;

  /// `null` là mọi cấp độ / mọi loại.
  String? get level => _level;
  String? get type => _type;

  Future<void> load({bool keepCurrent = false}) {
    final (filter, search, level, type) = (_filter, _search, _level, _type);
    return _exercises.load(
      (page) => _service.exercises(page: page, search: search, level: level, type: type, filter: filter),
      keepCurrent: keepCurrent,
    );
  }

  Future<void> loadMore() => _exercises.loadMore();

  Future<void> selectFilter(AdminExerciseFilter filter) {
    _filter = filter;
    return load(keepCurrent: true);
  }

  Future<void> selectLevel(String? level) {
    _level = level;
    return load(keepCurrent: true);
  }

  Future<void> selectType(String? type) {
    _type = type;
    return load(keepCurrent: true);
  }

  Future<void> searchExercises(String keyword) {
    _search = keyword.isEmpty ? null : keyword;
    return load(keepCurrent: true);
  }

  Future<String?> setActive(AdminExercise exercise, bool active) =>
      write(() => _service.setExerciseActive(exercise.id, active: active), refresh: _refresh);

  Future<String?> delete(AdminExercise exercise) =>
      write(() => _service.deleteExercise(exercise.id), refresh: _refresh);

  Future<void> _refresh() => _exercises.reload(keepCurrent: true);
}
