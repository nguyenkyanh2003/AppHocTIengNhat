import 'package:flutter/foundation.dart';

import '../../../core/network/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../models/kanji.dart';
import '../models/kanji_radical.dart';
import '../services/kanji_service.dart';

/// Hai cách duyệt kho Kanji.
enum KanjiBrowseMode {
  /// Danh sách chữ theo cấp độ, chữ hay gặp trước.
  list,

  /// Lưới bộ thủ; chọn một bộ thì xem các chữ cùng bộ.
  radicals,
}

/// Danh sách Kanji của màn tra cứu: lọc theo cấp độ, tải thêm khi cuộn, kết
/// quả tìm kiếm, hoặc học theo bộ thủ (lưới bộ → chữ của một bộ).
class KanjiProvider extends ChangeNotifier {
  KanjiProvider({KanjiService? service}) : _service = service ?? KanjiService();

  final KanjiService _service;
  late final _kanjis = PagedList<Kanji>(onChanged: _notify);
  ViewState<List<KanjiRadical>> _radicals = const ViewState.idle();
  KanjiBrowseMode _mode = KanjiBrowseMode.list;
  KanjiRadical? _radical;
  String? _level;
  String _search = '';
  bool _disposed = false;

  ViewState<List<Kanji>> get kanjis => _kanjis.state;
  bool get hasMore => _kanjis.hasMore;
  bool get isLoadingMore => _kanjis.isLoadingMore;
  String? get loadMoreError => _kanjis.loadMoreError;
  String? get selectedLevel => _level;
  String get searchQuery => _search;

  KanjiBrowseMode get mode => _mode;
  ViewState<List<KanjiRadical>> get radicals => _radicals;

  /// Bộ đang xem ở chế độ bộ thủ; `null` là đang ở lưới bộ.
  KanjiRadical? get selectedRadical => _radical;

  /// Đang hiện lưới bộ thủ (chưa chọn bộ, không tìm kiếm).
  bool get showsRadicalGrid => _mode == KanjiBrowseMode.radicals && _radical == null && _search.isEmpty;

  /// Tải lại từ đầu với bộ lọc đang chọn.
  Future<void> loadKanjis() {
    if (showsRadicalGrid) return loadRadicals();
    final level = _level;
    final keyword = _search;
    final radical = _mode == KanjiBrowseMode.radicals ? _radical?.number : null;
    return _kanjis.load(
        (page) => keyword.isEmpty ? _service.list(page: page, level: level, radical: radical) : _searchPage(keyword, level));
  }

  Future<void> loadMore() => _kanjis.loadMore();

  Future<void> loadRadicals() async {
    final level = _level;
    if (!_radicals.hasData) _radicals = const ViewState.loading();
    _notify();
    final result = await ViewState.guard(() => _service.radicals(level: level));
    // Người học đổi cấp trong lúc chờ thì bỏ kết quả của cấp cũ.
    if (level != _level) return;
    _radicals = result;
    _notify();
  }

  Future<void> filterByLevel(String? level) {
    _level = level;
    // Đổi cấp thì số chữ mỗi bộ đổi theo; bộ đang xem vẫn giữ.
    if (_mode == KanjiBrowseMode.radicals) _radicals = const ViewState.idle();
    return loadKanjis();
  }

  Future<void> setMode(KanjiBrowseMode mode) {
    if (mode == _mode) return Future.value();
    _mode = mode;
    _radical = null;
    _notify();
    return loadKanjis();
  }

  /// Chọn một bộ để xem các chữ của bộ; `null` là quay về lưới bộ.
  Future<void> selectRadical(KanjiRadical? radical) {
    _radical = radical;
    _notify();
    return loadKanjis();
  }

  /// Từ khoá rỗng là quay về danh sách theo cấp độ.
  Future<void> search(String keyword) {
    _search = keyword.trim();
    return loadKanjis();
  }

  /// Kết quả tìm kiếm là một trang duy nhất (server trả tối đa 50 chữ).
  Future<Paged<Kanji>> _searchPage(String keyword, String? level) async {
    final items = await _service.search(keyword, level: level);
    return Paged(items: items, page: 1, limit: items.length, total: items.length, totalPages: 1);
  }

  /// Về trạng thái chưa tải (đăng xuất).
  void clear() {
    _kanjis.clear();
    _radicals = const ViewState.idle();
    _mode = KanjiBrowseMode.list;
    _radical = null;
    _level = null;
    _search = '';
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
