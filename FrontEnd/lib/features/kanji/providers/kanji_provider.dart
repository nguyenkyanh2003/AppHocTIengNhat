import 'package:flutter/foundation.dart';

import '../../../core/network/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../models/kanji.dart';
import '../models/kanji_radical.dart';
import '../services/kanji_service.dart';

/// Màn Kanji học theo bộ thủ: lưới bộ của cấp đang chọn → các chữ của một bộ
/// (tải thêm khi cuộn); gõ tìm kiếm thì hiện kết quả trong cấp đang chọn.
class KanjiProvider extends ChangeNotifier {
  KanjiProvider({KanjiService? service}) : _service = service ?? KanjiService();

  final KanjiService _service;
  late final _kanjis = PagedList<Kanji>(onChanged: _notify);
  ViewState<List<KanjiRadical>> _radicals = const ViewState.idle();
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

  ViewState<List<KanjiRadical>> get radicals => _radicals;

  /// Bộ đang xem; `null` là đang ở lưới bộ.
  KanjiRadical? get selectedRadical => _radical;

  /// Đang hiện lưới bộ thủ (chưa chọn bộ, không tìm kiếm).
  bool get showsRadicalGrid => _radical == null && _search.isEmpty;

  /// Tải lại từ đầu với bộ lọc đang chọn.
  Future<void> loadKanjis() {
    if (showsRadicalGrid) return loadRadicals();
    final level = _level;
    final keyword = _search;
    final radical = _radical?.number;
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
    _radicals = const ViewState.idle();
    return loadKanjis();
  }

  /// Chọn một bộ để xem các chữ của bộ; `null` là quay về lưới bộ.
  Future<void> selectRadical(KanjiRadical? radical) {
    _radical = radical;
    _notify();
    return loadKanjis();
  }

  /// Từ khoá rỗng là quay về lưới bộ (hoặc bộ đang xem).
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
