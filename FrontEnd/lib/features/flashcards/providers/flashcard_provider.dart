import 'package:flutter/foundation.dart';

import '../../../core/state/detail_state.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../models/flashcard_deck.dart';
import '../services/flashcard_service.dart';

/// Bộ thẻ của người học: danh sách (tải thêm khi cuộn), bộ đang mở và các thao
/// tác sửa bộ/thẻ.
///
/// Mọi thao tác ghi trả `null` khi xong hoặc câu báo lỗi để màn hiện. Ghi xong
/// thì bộ đang mở cập nhật theo bản server trả, danh sách đã mở được tải lại.
class FlashcardProvider extends ChangeNotifier {
  FlashcardProvider({FlashcardService? service}) : _service = service ?? FlashcardService();

  final FlashcardService _service;
  late final _decks = PagedList<FlashcardDeck>(onChanged: _notify);

  /// Mỗi bộ đang mở một chỗ: mở "Phần nghe" từ "Bài 28" rồi quay lại thì trang
  /// "Bài 28" bên dưới vẫn còn nội dung.
  final _details = <String, DetailState<FlashcardDeck>>{};
  ViewState<List<FlashcardDeck>> _outline = const ViewState.idle();
  int _outlineGeneration = 0;
  String? _openingStudyId;
  bool _saving = false;
  bool _disposed = false;

  ViewState<List<FlashcardDeck>> get decks => _decks.state;
  bool get hasMore => _decks.hasMore;
  bool get isLoadingMore => _decks.isLoadingMore;
  String? get loadMoreError => _decks.loadMoreError;
  bool get isSaving => _saving;

  /// Mọi bộ kể cả bộ con, để chọn nơi chuyển bộ hay lưu thẻ vào.
  ViewState<List<FlashcardDeck>> get outline => _outline;

  /// Bộ đang lấy thẻ để vào học, để nút "Học" của nó hiện vòng xoay.
  String? get openingStudyId => _openingStudyId;

  /// Chi tiết của đúng bộ [id]; bộ chưa mở coi như đang tải.
  ViewState<FlashcardDeck> detailOf(String id) => _details[id]?.of(id) ?? const ViewState.loading();

  Future<void> loadDecks() => _decks.load((page) => _service.listMine(page: page));

  Future<void> loadMore() => _decks.loadMore();

  Future<void> loadDetail(String id) => _detailFor(id).load(id, () => _service.detail(id));

  /// Làm mới bộ đang hiện khi quay lại nó: bộ con vừa mở có thể đã đổi.
  Future<void> refreshDetail(String id) => _detailFor(id).refresh(id, () => _service.detail(id));

  DetailState<FlashcardDeck> _detailFor(String id) =>
      _details.putIfAbsent(id, () => DetailState(idOf: (deck) => deck.id, onChanged: _notify));

  Future<void> loadOutline() async {
    final generation = ++_outlineGeneration;
    if (!_outline.hasData) _outline = const ViewState.loading();
    _notify();
    final result = await ViewState.guard(_service.outline);
    if (generation != _outlineGeneration) return;
    _outline = result;
    _notify();
  }

  /// Bộ kèm đủ thẻ để vào học. Bộ không có bộ con thì dùng luôn thẻ đang có.
  /// `null` khi đang mở một bộ khác.
  Future<ViewState<FlashcardDeck>?> openStudy(FlashcardDeck deck) async {
    if (deck.deckCount == 0 && deck.cards.isNotEmpty) return ViewState.data(deck);
    if (_openingStudyId != null) return null;
    _openingStudyId = deck.id;
    _notify();
    final result = await ViewState.guard(() => _service.studyDeck(deck.id));
    _openingStudyId = null;
    _notify();
    return result;
  }

  /// Trả cả bộ vừa tạo để màn mở thẳng bộ đó cho người học thêm thẻ.
  Future<ViewState<FlashcardDeck>> createDeck(FlashcardDeckDraft draft) => _save(() => _service.createDeck(draft));

  Future<String?> updateDeck(String id, {required String title, required String description}) =>
      _write(() => _service.updateDeck(id, title: title, description: description));

  Future<String?> moveDeck(String id, String? parentId) => _write(() => _service.moveDeck(id, parentId));

  Future<String?> addCard(String deckId, FlashcardCardDraft card) => _write(() => _service.addCard(deckId, card));

  Future<String?> updateCard(String deckId, String cardId, FlashcardCardDraft card) =>
      _write(() => _service.updateCard(deckId, cardId, card));

  Future<String?> deleteCard(String deckId, String cardId) => _write(() => _service.deleteCard(deckId, cardId));

  /// Lối tắt của hộp "Thêm vào bộ thẻ": tạo bộ mới thuộc loại [category] rồi thêm thẻ vào đó.
  Future<String?> addCardToNewDeck(String title, FlashcardCardDraft card, {String category = 'vocabulary'}) =>
      _write(() async {
        final deck = await _service.createDeck(FlashcardDeckDraft(title: title, category: category));
        return _service.addCard(deck.id, card);
      });

  Future<String?> deleteDeck(String id) async {
    final result = await ViewState.guard(() => _service.deleteDeck(id));
    if (!result.hasData) return result.errorOrNull;
    _details.remove(id)?.clear();
    _reloadOpenList();
    return null;
  }

  /// Đếm lượt học là phụ: hỏng thì bỏ qua, không chặn người học vào học.
  Future<void> recordStudy(String id) => ViewState.guard(() => _service.recordStudy(id));

  /// Về trạng thái chưa tải (đăng xuất).
  void clear() {
    _decks.clear();
    for (final detail in _details.values) {
      detail.clear();
    }
    _details.clear();
    _outlineGeneration++;
    _outline = const ViewState.idle();
    _notify();
  }

  Future<String?> _write(Future<FlashcardDeck> Function() action) async => (await _save(action)).errorOrNull;

  Future<ViewState<FlashcardDeck>> _save(Future<FlashcardDeck> Function() action) async {
    if (_saving) return const ViewState.failure('Thao tác trước vẫn đang được lưu.');
    _saving = true;
    _notify();

    final result = await ViewState.guard(action);
    _saving = false;
    if (result case ViewData(:final value)) _details[value.id]?.replace(value);
    _notify();
    if (result.hasData) _reloadOpenList();
    return result;
  }

  void _reloadOpenList() {
    if (_decks.state is! ViewIdle) _decks.reload();
    if (_outline is! ViewIdle) loadOutline();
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
