import 'package:flutter/foundation.dart';

import '../../../core/state/view_state.dart';
import '../../kana/models/kana_progress.dart';
import '../../kana/services/kana_progress_service.dart';
import '../../lessons/models/lesson_level.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../models/next_lesson.dart';
import '../services/home_service.dart';

/// Trạng thái các khối dữ liệu riêng của Trang chủ: bài học tiếp theo, từ
/// mới hôm nay và tiến độ bảng chữ cái (để thẻ người mới không mời học lại
/// hàng あ khi người học đã thuộc). Chuỗi ngày / XP, tin tức và số thông báo chưa đọc đã có
/// provider riêng (`StreakProvider`, `NewsProvider`, `NotificationProvider`).
class HomeProvider extends ChangeNotifier {
  HomeProvider({HomeService? service, KanaProgressService? kana, DateTime Function()? clock})
      : _service = service ?? HomeService(),
        _kanaService = kana ?? KanaProgressService(),
        _clock = clock ?? DateTime.now;

  final HomeService _service;
  final KanaProgressService _kanaService;
  final DateTime Function() _clock;

  ViewState<NextLesson?> _nextLesson = const ViewState.idle();
  ViewState<Vocabulary?> _wordOfDay = const ViewState.idle();
  KanaProgress? _kana;
  String? _userKey;
  String? _userLevel;
  int _generation = 0;
  int _kanaGeneration = 0;

  ViewState<NextLesson?> get nextLesson => _nextLesson;
  ViewState<Vocabulary?> get wordOfDay => _wordOfDay;

  /// Tiến độ bảng chữ lưu trên máy; `null` khi chưa đọc được (coi như chưa học).
  KanaProgress? get kanaProgress => _kana;

  /// Nạp (lại) cả hai khối bằng một lời gọi; lỗi thì cả hai cùng báo lỗi (chuỗi
  /// ngày, nhiệm vụ, tin tức vẫn tải riêng nên không hỏng theo).
  ///
  /// Đang có dữ liệu thì giữ nguyên trong lúc làm mới (kéo xuống để làm mới),
  /// không chớp về trạng thái đang tải.
  Future<void> load({required String? userLevel, String? userKey}) async {
    final generation = ++_generation;
    if (_userKey != userKey) {
      _kana = null;
      _nextLesson = const ViewState.idle();
      _wordOfDay = const ViewState.idle();
    }
    _userKey = userKey;
    _userLevel = userLevel;
    final kana = refreshKana();
    final lessonLevel = defaultLessonLevel(userLevel);
    final wordLevel = normalizeJlptLevel(userLevel) ?? kLessonLevels.first;
    if (!_nextLesson.hasData) _nextLesson = const ViewState.loading();
    if (!_wordOfDay.hasData) _wordOfDay = const ViewState.loading();
    notifyListeners();

    final result = await ViewState.guard(() => _service.loadToday(
          fallbackLevel: lessonLevel,
          wordLevel: wordLevel,
          today: _clock(),
        ));
    await kana;
    // Đăng xuất / đổi tài khoản trong lúc chờ: kết quả của lần nạp cũ bỏ đi.
    if (generation != _generation) return;

    switch (result) {
      case ViewData(:final value):
        _nextLesson = ViewState.data(value.nextLesson);
        _wordOfDay = ViewState.data(value.wordOfDay);
      case ViewFailure(:final message):
        _nextLesson = _keepOnFailure(_nextLesson, ViewState.failure(message));
        _wordOfDay = _keepOnFailure(_wordOfDay, ViewState.failure(message));
      case ViewIdle() || ViewLoading():
        break;
    }
    notifyListeners();
  }

  /// Cập nhật gợi ý và số bài đã học khi Trang chủ còn nằm dưới màn học.
  /// Mở thẳng bài bằng liên kết thì Trang chủ sẽ tự nạp ở lần vào đầu tiên.
  Future<void> refreshAfterStudy() async {
    if (_userKey == null) return;
    await load(userLevel: _userLevel, userKey: _userKey);
  }

  /// Đọc lại tiến độ bảng chữ, vd. khi người học luyện xong một hàng rồi quay
  /// về. Đọc lỗi thì giữ bản cũ: thẻ chỉ dùng nó để chọn lời mời.
  Future<void> refreshKana() async {
    final generation = ++_kanaGeneration;
    final userKey = _userKey;
    if (userKey == null) return;
    final result = await ViewState.guard(() => _kanaService.load(userKey));
    if (generation != _kanaGeneration || !result.hasData) return;
    _kana = result.valueOrNull;
    notifyListeners();
  }

  /// Làm mới thất bại mà đang có dữ liệu thì giữ dữ liệu cũ.
  ViewState<T> _keepOnFailure<T>(ViewState<T> current, ViewState<T> next) =>
      next is ViewFailure<T> && current.hasData ? current : next;

  void clear() {
    _generation++;
    _kanaGeneration++;
    _kana = null;
    _userKey = null;
    _userLevel = null;
    _nextLesson = const ViewState.idle();
    _wordOfDay = const ViewState.idle();
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    _kanaGeneration++;
    super.dispose();
  }
}
