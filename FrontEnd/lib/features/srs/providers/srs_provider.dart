import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/view_state.dart';
import '../models/srs_card.dart';
import '../models/srs_progress.dart';
import '../models/srs_tally.dart';
import '../services/srs_service.dart';

/// Phiên ôn tập SRS: hàng thẻ đến hạn (từ vựng và Kanji, hoặc một loại theo
/// bộ lọc), lật thẻ, tự đánh giá, bỏ qua, đặt lại, xoá — và badge số thẻ đến hạn.
///
/// Hàng thẻ lấy theo **đợt**: làm hết đợt cục bộ rồi xin đợt kế tiếp kèm danh
/// sách thẻ đã xử lý trong phiên, để thẻ bỏ qua không chiếm chỗ của thẻ phía
/// sau (spec SRS §3.4). Thẻ chỉ vào danh sách đó khi **chắc** đã xử lý xong —
/// lỗi mạng hay lỗi máy chủ chưa rõ kết quả thì thẻ ở lại để thử lại.
///
/// **Hoàn tác có giới hạn.** Lượt chấm chưa gửi ngay: thẻ chuyển đi, còn lượt
/// chấm chờ [undoWindow] để người học bấm nhầm kịp lấy lại. Chỉ lượt **vừa
/// chấm** hoàn tác được — chấm thẻ kế tiếp, bỏ qua, đặt lại, xoá hay mở phiên
/// mới đều gửi lượt đang chờ trước. Đã gửi rồi thì không hoàn tác: server đã
/// ghi lịch và XP, rút lại sẽ phải đụng tới nhật ký hoạt động.
class SrsProvider extends ChangeNotifier {
  SrsProvider({SrsService? service, this.undoWindow = defaultUndoWindow}) : _service = service ?? SrsService();

  final SrsService _service;

  /// Đủ để nhận ra mình bấm nhầm, chưa đủ lâu để người học quên là đang chờ.
  static const Duration defaultUndoWindow = Duration(seconds: 8);

  /// Thời gian một lượt chấm chờ trước khi gửi. `Duration.zero` tắt hoàn tác:
  /// chấm là gửi ngay.
  final Duration undoWindow;

  /// Trần số thẻ xử lý trong một phiên — cũng là trần danh sách loại trừ mà
  /// server nhận. Đạt trần thì kết thúc phiên, mở phiên mới để ôn tiếp.
  static const int sessionLimit = 200;

  ViewState<List<SrsCard>> _session = const ViewState.idle();
  ViewState<SrsStats> _stats = const ViewState.idle();
  /// `_id` của các thẻ đã xử lý: một từ vựng và một Kanji có thể trùng `itemId`.
  final Set<String> _handled = {};
  SrsTally _tally = const SrsTally();
  int? _dueCount;

  /// Số thẻ đến hạn của loại đang lọc lúc mở phiên; `null` khi chưa đọc được.
  int? _sessionDue;
  String? _typeFilter;

  bool _revealed = false;
  bool _busy = false;
  String? _actionError;
  Future<void> Function()? _retryAction;
  String? _notice;

  ({SrsCard card, bool remembered})? _pending;
  Timer? _undoTimer;
  Future<void>? _flushing;
  Completer<void>? _saved;

  /// Tăng mỗi lần mở phiên mới: đợt thẻ về muộn của phiên cũ bị bỏ.
  int _generation = 0;
  bool _disposed = false;

  /// Hàng thẻ còn lại của đợt hiện tại; thẻ đầu là thẻ đang ôn. Rỗng nghĩa là
  /// phiên đã kết thúc.
  ViewState<List<SrsCard>> get sessionState => _session;
  ViewState<SrsStats> get statsState => _stats;
  SrsCard? get currentCard {
    final cards = _session.valueOrNull;
    return cards == null || cards.isEmpty ? null : cards.first;
  }

  bool get isFinished => _session.valueOrNull?.isEmpty ?? false;
  bool get isRevealed => _revealed;
  bool get isBusy => _busy;
  SrsTally get tally => _tally;
  int get handledCount => _handled.length;

  /// Số thẻ đến hạn (mọi loại) của toàn tài khoản, `null` khi chưa tải được lần nào.
  int? get dueCount => _dueCount;

  /// Số thẻ của cả phiên: thẻ đến hạn lúc mở phiên, tối đa [sessionLimit].
  ///
  /// Server trả từng đợt 20 thẻ; đếm theo đợt thì 38 thẻ đến hạn hiện thành
  /// "Thẻ 1 / 20", hết 20 thẻ lại nhảy lên 38. Chưa đọc được số đến hạn thì là số
  /// thẻ đã biết (đã xử lý cộng đợt đang mở).
  int get sessionTotal {
    final known = _handled.length + (_session.valueOrNull?.length ?? 0);
    final due = _sessionDue;
    return due == null ? known : math.max(known, math.min(due, sessionLimit));
  }

  /// Loại thẻ của phiên ([SrsProgress.itemTypeVocabulary] / [SrsProgress.itemTypeKanji]);
  /// `null` là mọi loại.
  String? get typeFilter => _typeFilter;

  /// Lượt vừa chấm còn hoàn tác được không. Không trong lúc đang tải đợt mới:
  /// đợt về sau sẽ đè mất thẻ vừa lấy lại.
  bool get canUndo => _pending != null && !_session.isLoading;

  /// Lượt đang chờ là "Nhớ" hay "Chưa nhớ"; `null` khi không có gì để hoàn tác.
  bool? get pendingRemembered => _pending?.remembered;

  /// Xong khi lượt đang chờ đã gửi (hay bị hoàn tác); xong ngay khi không có gì
  /// chờ. Màn ôn đợi cái này rồi mới làm mới XP và chuỗi ngày.
  Future<void> whenSaved() => _saved?.future ?? Future.value();

  /// Lỗi của thao tác vừa rồi; thẻ vẫn giữ nguyên để [retry].
  String? get actionError => _actionError;

  /// Thông báo một lần (thẻ vừa bị đổi ở nơi khác...). Đọc xong thì xoá.
  String? consumeNotice() {
    final notice = _notice;
    _notice = null;
    return notice;
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> startSession() async {
    await _flushPending();
    final generation = ++_generation;
    _handled.clear();
    _tally = const SrsTally();
    _stats = const ViewState.idle();
    _sessionDue = null;
    _clearCardState();
    _session = const ViewState.loading();
    _notify();
    await Future.wait([_fetchNextBatch(generation), _loadSessionDue(generation)]);
  }

  Future<void> _loadSessionDue(int generation) async {
    final due = await ViewState.guard(() => _service.fetchDueCount(itemType: _typeFilter));
    if (generation != _generation || _disposed) return;
    _sessionDue = due.valueOrNull;
    _notify();
  }

  /// Đổi loại thẻ cần ôn. Thẻ đã xử lý và số liệu thuộc phiên cũ, nên đổi bộ
  /// lọc là mở phiên mới.
  Future<void> setTypeFilter(String? itemType) async {
    if (itemType == _typeFilter) return;
    _typeFilter = itemType;
    await startSession();
  }

  /// Tải lại đợt thẻ sau khi lấy đợt bị lỗi, giữ nguyên số liệu phiên.
  Future<void> reloadBatch() async {
    final generation = _generation;
    _session = const ViewState.loading();
    _notify();
    await _fetchNextBatch(generation);
  }

  Future<void> loadDueCount() async {
    final result = await ViewState.guard(_service.fetchDueCount);
    // Badge lỗi thì giữ số cũ: một lần mất mạng không nên làm badge biến mất.
    if (result.valueOrNull != null) _dueCount = result.valueOrNull;
    _notify();
  }

  void reveal() {
    if (currentCard == null || _busy) return;
    _revealed = true;
    _notify();
  }

  /// Bỏ qua trong phiên: không đổi gì ở server, thẻ quay lại ở phiên sau.
  Future<void> skip() async {
    final card = currentCard;
    if (card == null || _busy) return;
    if (_hasUnsaved && !await _settleBefore(card)) return;
    _tally = _tally.add(skipped: 1);
    await _finishCard(card);
  }

  /// Chấm thẻ đang mở. Có [undoWindow] thì lượt chấm chờ để hoàn tác được và
  /// chỉ nhận khi thẻ đã lật — không chấm một thẻ chưa thấy mặt sau.
  Future<void> answer({required bool remembered}) =>
      undoWindow == Duration.zero ? _answerNow(remembered) : _answerLater(remembered);

  Future<void> _answerLater(bool remembered) async {
    final card = currentCard;
    if (card == null || _busy || !_revealed || card.unavailable) return;
    if (_hasUnsaved && !await _settleBefore(card)) return;

    _pending = (card: card, remembered: remembered);
    _saved = Completer<void>();
    _tally = remembered ? _tally.add(remembered: 1) : _tally.add(forgotten: 1);
    _undoTimer = Timer(undoWindow, _flushPending);
    await _finishCard(card);
  }

  /// Lấy lại lượt vừa chấm: thẻ về đầu hàng, đã lật, số liệu phiên trừ lại.
  void undo() {
    final pending = _pending;
    if (pending == null || !canUndo) return;
    _undoTimer?.cancel();
    _pending = null;
    _putBack(pending);
    _completeSaved();
    _notify();
  }

  Future<void> _answerNow(bool remembered) => _mutate((card) async {
        await _service.review(
          itemId: card.itemId,
          itemType: card.itemType,
          isCorrect: remembered,
          expectedNextReview: card.progress.nextReview,
        );
        _tally = remembered ? _tally.add(remembered: 1) : _tally.add(forgotten: 1);
      });

  Future<void> resetCurrent() => _mutate((card) async {
        await _service.reset(
          itemId: card.itemId,
          itemType: card.itemType,
          expectedNextReview: card.progress.nextReview,
        );
        _tally = _tally.add(reset: 1);
      });

  Future<void> removeCurrent() => _mutate((card) async {
        await _service.remove(itemId: card.itemId, itemType: card.itemType);
        _tally = _tally.add(removed: 1);
      });

  Future<void> retry() async => _retryAction?.call();

  /// Đặt lại lịch của một thẻ ngoài phiên ôn (màn chi tiết), kể cả khi chưa
  /// đến hạn. Lỗi được ném lại để màn gọi tự báo.
  Future<SrsProgress> resetSchedule({
    required String itemId,
    required String itemType,
    required DateTime expectedNextReview,
  }) async {
    final progress = await _service.reset(
      itemId: itemId,
      itemType: itemType,
      expectedNextReview: expectedNextReview,
    );
    await loadDueCount();
    return progress;
  }

  void clear() {
    // Đăng xuất: phiên đã hết, gửi lượt đang chờ cũng không còn ai nhận.
    _undoTimer?.cancel();
    _pending = null;
    _completeSaved();
    _generation++;
    _handled.clear();
    _tally = const SrsTally();
    _session = const ViewState.idle();
    _stats = const ViewState.idle();
    _dueCount = null;
    _typeFilter = null;
    _clearCardState();
    _notify();
  }

  // --- nội bộ ---------------------------------------------------------------

  void _clearCardState() {
    _revealed = false;
    _busy = false;
    _actionError = null;
    _retryAction = null;
    _notice = null;
  }

  /// Chạy một thao tác ghi trên thẻ đang ôn, khoá nút cho tới khi xong.
  ///
  /// Chỉ chuyển thẻ sau khi server trả lời rõ ràng. Lỗi mạng/máy chủ giữ thẻ
  /// và danh sách nguyên vẹn, kèm nút thử lại — không tự gửi lại.
  ///
  /// Bắt lỗi tại đây thay vì qua [ViewState.guard]: cách xử lý phụ thuộc mã
  /// lỗi (404, `SRS_NOT_DUE`...), mà guard chỉ giữ lại câu thông báo — và lỗi
  /// một thao tác không được thay cả phiên bằng [ViewFailure].
  Future<void> _mutate(Future<void> Function(SrsCard card) action) async {
    final card = currentCard;
    if (card == null || _busy) return;
    if (_hasUnsaved && !await _settleBefore(card)) return;

    _busy = true;
    _actionError = null;
    _retryAction = null;
    _notify();

    try {
      await action(card);
      _busy = false;
      await _finishCard(card);
      await loadDueCount();
    } on ApiException catch (error) {
      _busy = false;
      await _handleRejection(card, error, () => _mutate(action));
    } catch (_) {
      _busy = false;
      _actionError = 'Đã có lỗi xảy ra. Vui lòng thử lại.';
      _retryAction = () => _mutate(action);
      _notify();
    }
  }

  /// Phân loại lỗi theo mã của server (spec SRS §3.5–3.6).
  Future<void> _handleRejection(
    SrsCard card,
    ApiException error,
    Future<void> Function() retry,
  ) async {
    final current = error.details?['current_progress'];

    if (error.statusCode == 404) {
      _notice = 'Thẻ này không còn trong lịch ôn.';
      await _finishCard(card);
    } else if (error.code == 'SRS_NOT_DUE') {
      _notice = 'Thẻ này vừa được ôn ở nơi khác và chưa đến hạn lại.';
      await _finishCard(card);
    } else if (error.code == 'SRS_PROGRESS_CHANGED' && current is Map) {
      // Vẫn đến hạn nhưng lịch đã đổi: nạp trạng thái mới, bắt chọn lại.
      _replaceCurrent(card.copyWith(
        progress: SrsProgress.fromJson(Map<String, dynamic>.from(current)),
      ));
      _notice = 'Lịch ôn của thẻ vừa thay đổi. Hãy lật thẻ và chọn lại.';
    } else if (error.code == 'ITEM_UNAVAILABLE') {
      _replaceCurrent(card.copyWith(unavailable: true));
      _notice = 'Nội dung của thẻ không còn tồn tại. Hãy bỏ qua hoặc xoá thẻ.';
    } else {
      _actionError = error.message;
      _retryAction = retry;
    }
    _notify();
  }

  void _replaceCurrent(SrsCard card) {
    final cards = [...?_session.valueOrNull];
    if (cards.isEmpty) return;
    cards[0] = card;
    _session = ViewState.data(cards);
    _revealed = false;
  }

  /// Thẻ đã xử lý xong: ghi vào danh sách loại trừ, sang thẻ kế, hết đợt thì
  /// xin đợt mới.
  Future<void> _finishCard(SrsCard card) async {
    _handled.add(card.progress.id);
    _revealed = false;
    _actionError = null;
    _retryAction = null;

    final remaining = [...?_session.valueOrNull]..removeWhere((c) => c.progress.id == card.progress.id);
    _session = ViewState.data(remaining);
    _notify();
    if (remaining.isEmpty) await _fetchNextBatch(_generation);
  }

  Future<void> _fetchNextBatch(int generation) async {
    final room = sessionLimit - _handled.length;
    final result = room <= 0
        ? const ViewData<List<SrsCard>>([])
        : await ViewState.guard(() async => (await _service.fetchDue(
              excludeCardIds: _handled.toList(),
              limit: room < SrsService.defaultLimit ? room : SrsService.defaultLimit,
              itemType: _typeFilter,
            ))
                .cards);
    if (generation != _generation || _disposed) return;

    _session = result;
    _notify();
    // Lượt cuối còn chờ hoàn tác: tóm tắt đọc số liệu sau khi nó được gửi.
    if (isFinished && _pending == null) await _loadSummary(generation);
  }

  // --- hoàn tác ----------------------------------------------------------------

  /// Gửi lượt đang chờ (nếu có) trước một thao tác khác trên [card]. `false`
  /// khi gửi lỗi và thẻ vừa chấm đã quay lại đầu hàng — thao tác định làm là
  /// cho một thẻ không còn đang mở nữa.
  Future<bool> _settleBefore(SrsCard card) async {
    _busy = true;
    _notify();
    await _flushPending();
    _busy = false;
    _notify();
    return currentCard?.progress.id == card.progress.id;
  }

  /// Có lượt chưa gửi xong. Chỉ chờ [_settleBefore] khi đúng vậy: `await` dù
  /// không có gì cũng nhường lượt chạy, và cú bấm đúp lọt qua trước khi nút khoá.
  bool get _hasUnsaved => _pending != null || _flushing != null;

  Future<void> _flushPending() {
    final pending = _pending;
    if (pending == null) return _flushing ?? Future.value();
    _undoTimer?.cancel();
    _pending = null;
    final flushing = _flushing = _commit(pending).whenComplete(() {
      _flushing = null;
      _completeSaved();
    });
    _notify();
    return flushing;
  }

  Future<void> _commit(({SrsCard card, bool remembered}) pending) async {
    final (:card, :remembered) = pending;
    try {
      await _service.review(
        itemId: card.itemId,
        itemType: card.itemType,
        isCorrect: remembered,
        expectedNextReview: card.progress.nextReview,
      );
      if (_disposed) return;
      await loadDueCount();
      if (isFinished && _stats is ViewIdle) await _loadSummary(_generation);
    } on ApiException catch (error) {
      if (_disposed) return;
      _putBack(pending);
      // Thử lại là người học chủ động gửi: gửi ngay, không chờ hoàn tác lần nữa.
      await _handleRejection(card, error, () => _answerNow(remembered));
    } catch (_) {
      if (_disposed) return;
      _putBack(pending);
      _actionError = 'Chưa lưu được lượt chấm thẻ này. Vui lòng thử lại.';
      _retryAction = () => _answerNow(remembered);
      _notify();
    }
  }

  /// Đưa thẻ của lượt chờ về đầu hàng như lúc vừa lật, trừ lại số liệu phiên.
  void _putBack(({SrsCard card, bool remembered}) pending) {
    final card = pending.card;
    _handled.remove(card.progress.id);
    _tally = pending.remembered ? _tally.add(remembered: -1) : _tally.add(forgotten: -1);
    final rest = [...?_session.valueOrNull]..removeWhere((c) => c.progress.id == card.progress.id);
    _session = ViewState.data([card, ...rest]);
    _stats = const ViewState.idle();
    _revealed = true;
    _actionError = null;
    _retryAction = null;
  }

  void _completeSaved() {
    final saved = _saved;
    _saved = null;
    if (saved != null && !saved.isCompleted) saved.complete();
  }

  /// Hết phiên: tải phân bố hộp và số thẻ còn đến hạn cho màn tóm tắt.
  Future<void> _loadSummary(int generation) async {
    _stats = const ViewState.loading();
    _notify();
    final stats = await ViewState.guard(() => _service.fetchStats(itemType: _typeFilter));
    if (generation != _generation || _disposed) return;
    _stats = stats;
    // Badge đếm mọi loại: số của phiên đang lọc chỉ thay được khi không lọc.
    if (stats.valueOrNull != null && _typeFilter == null) _dueCount = stats.valueOrNull!.dueCount;
    _notify();
  }
}
