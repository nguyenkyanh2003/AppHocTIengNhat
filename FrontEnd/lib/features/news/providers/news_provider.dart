import 'package:flutter/foundation.dart';

import '../../../core/network/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../../lessons/models/lesson_level.dart';
import '../../vocabulary/services/vocabulary_service.dart';
import '../models/news.dart';
import '../models/news_reading.dart';
import '../services/news_service.dart';

/// Danh sách tin (dùng chung cho trang tin và băng tin ở trang chủ) và bài đang
/// đọc, kèm bản đọc chạm-để-tra của bài đó.
class NewsProvider extends ChangeNotifier {
  NewsProvider({NewsService? service, VocabularyService? vocabulary})
      : _service = service ?? NewsService(),
        _vocabulary = vocabulary ?? VocabularyService();

  final NewsService _service;
  final VocabularyService _vocabulary;
  late final _list = PagedList<News>(onChanged: _notify);

  ViewState<News> _detail = const ViewState.idle();
  List<News> _related = const [];
  ViewState<NewsReading> _reading = const ViewState.idle();
  int _detailGeneration = 0;
  int _session = 0;
  bool _furigana = true;

  /// Từ đã đưa vào lịch ôn trong phiên, để nút trong tấm tra từ hiện "Đã thêm".
  final Set<String> _inReview = {};

  /// Tin yêu thích chỉ giữ trong phiên — chưa có API lưu.
  final Set<String> _bookmarks = {};
  bool _disposed = false;

  ViewState<List<News>> get listState => _list.state;

  /// Danh sách đang có (rỗng khi chưa tải xong), cho băng tin ở trang chủ.
  List<News> get newsList => _list.state.valueOrNull ?? const [];
  bool get hasMore => _list.hasMore;
  bool get isLoadingMore => _list.isLoadingMore;
  String? get loadMoreError => _list.loadMoreError;

  ViewState<News> get detailState => _detail;
  List<News> get related => _related;

  /// Bản đọc của bài đang mở. Lỗi hay chưa có thì bài vẫn đọc bằng HTML gốc.
  ViewState<NewsReading> get readingState => _reading;
  bool get furigana => _furigana;
  bool isInReview(String vocabularyId) => _inReview.contains(vocabularyId);

  bool isBookmarked(String newsId) => _bookmarks.contains(newsId);
  List<News> get bookmarkedNews => newsList.where((news) => isBookmarked(news.id)).toList();

  Future<void> load({String? level, String? search}) =>
      _list.load((page) => _service.list(page: page, level: level, search: search));

  /// Bài hợp trình độ [level]: đúng cấp đó; cấp đó chưa có bài thì lấy cấp gần
  /// nhất có bài, ưu tiên khó hơn một bậc (đọc hơi quá sức một chút là vừa).
  /// Người mới học N5 vì vậy không gặp ngay bài N2, cũng không gặp danh sách
  /// rỗng khi kho chưa có bài N5. Trả về cấp đang hiện; các trang sau và kéo để
  /// làm mới dùng đúng cấp đó.
  Future<String> loadForLevel(String level) async {
    var shown = level;
    await _list.load((page) async {
      if (page > 1) return _service.list(page: page, level: shown);
      Paged<News>? asked;
      for (final candidate in nearestLevels(level)) {
        final result = await _service.list(page: 1, level: candidate);
        asked ??= result;
        if (result.items.isNotEmpty) {
          shown = candidate;
          return result;
        }
      }
      shown = level;
      return asked!;
    });
    return shown;
  }

  Future<void> loadMore() => _list.loadMore();

  /// Tải lại đúng bộ lọc đang hiện; chưa tải lần nào thì tải tin mới nhất.
  Future<void> refresh() => _list.state is ViewIdle ? load() : _list.reload();

  /// Bài hiện ngay khi tải xong; bản đọc và tin liên quan là phần phụ tải sau.
  /// Tin liên quan hỏng thì khối đó ẩn đi; bản đọc hỏng thì bài đọc bằng HTML gốc.
  Future<void> loadDetail(String id) async {
    final generation = ++_detailGeneration;
    _detail = const ViewState.loading();
    _reading = const ViewState.idle();
    _related = const [];
    _notify();

    final detail = await ViewState.guard(() => _service.detail(id));
    if (generation != _detailGeneration) return;
    _detail = detail;
    _notify();
    if (!detail.hasData) return;

    await Future.wait([
      _loadReading(id, generation),
      ViewState.guard(() => _service.related(id)).then((related) {
        if (generation != _detailGeneration) return;
        _related = related.valueOrNull ?? const [];
        _notify();
      }),
    ]);
  }

  /// Thử lại riêng bản đọc của bài đang mở.
  Future<void> retryReading() async {
    final id = _detail.valueOrNull?.id;
    if (id == null || _reading.isLoading) return;
    await _loadReading(id, _detailGeneration);
  }

  Future<void> _loadReading(String id, int generation) async {
    _reading = const ViewState.loading();
    _notify();
    final reading = await ViewState.guard(() => _service.reading(id));
    if (generation != _detailGeneration) return;
    _reading = reading;
    _notify();
  }

  void toggleFurigana() {
    _furigana = !_furigana;
    _notify();
  }

  /// Đưa một từ gặp trong bài vào lịch ôn. Trả về `false` khi chưa thêm được
  /// (mất mạng, chưa đăng nhập) để tấm tra từ báo lại.
  Future<bool> addToReview(String vocabularyId) async {
    if (_inReview.contains(vocabularyId)) return true;
    final session = _session;
    final added = await ViewState.guard(() => _vocabulary.markAsLearned(vocabularyId));
    if (session != _session || added.errorOrNull != null) return false;
    _inReview.add(vocabularyId);
    _notify();
    return true;
  }

  void toggleBookmark(String newsId) {
    if (!_bookmarks.remove(newsId)) _bookmarks.add(newsId);
    _notify();
  }

  void clear() {
    _session++;
    _detailGeneration++;
    _inReview.clear();
    _bookmarks.clear();
    _furigana = true;
    _detail = const ViewState.idle();
    _reading = const ViewState.idle();
    _related = const [];
    _list.clear();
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

/// [level] rồi các cấp còn lại theo khoảng cách tới nó; cùng khoảng cách thì cấp
/// khó hơn trước. `N5` → N5, N4, N3, N2, N1; `N3` → N3, N2, N4, N1, N5.
@visibleForTesting
List<String> nearestLevels(String level) {
  final start = kJlptLevels.indexOf(level);
  if (start < 0) return [level];
  return [
    for (var distance = 0; distance < kJlptLevels.length; distance++)
      for (final index in {start + distance, start - distance})
        if (index >= 0 && index < kJlptLevels.length) kJlptLevels[index],
  ];
}
