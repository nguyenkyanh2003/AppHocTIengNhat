import 'dart:math' as math;

/// Một phiên học thẻ: thẻ "Đã nhớ" thì xong, thẻ "Chưa nhớ" được xếp xuống cuối
/// hàng để gặp lại trong cùng phiên — cho tới khi mọi thẻ đều nhớ.
///
/// Chỉ sống trong phiên (không ghi lên server): lịch ôn dài hạn là việc của SRS.
class FlashcardSession<T> {
  FlashcardSession(List<T> cards, {math.Random? random})
      : _cards = List.of(cards),
        _random = random ?? math.Random() {
    _queue = List.of(_cards)..shuffle(_random);
  }

  final List<T> _cards;
  final math.Random _random;
  late List<T> _queue;
  int _known = 0;
  int _again = 0;

  int get total => _cards.length;

  /// Số thẻ đã nhớ trong phiên.
  int get known => _known;

  /// Số lần bấm "Chưa nhớ" (một thẻ có thể bị đếm nhiều lần).
  int get againCount => _again;

  bool get isFinished => _queue.isEmpty;

  /// Thẻ đang học; `null` khi đã xong phiên.
  T? get current => _queue.isEmpty ? null : _queue.first;

  /// Vị trí hiển thị "3 / 20": thẻ thứ mấy trong số thẻ chưa xong.
  int get position => math.min(_known + 1, total);

  /// Tỉ lệ hoàn thành phiên, 0–1.
  double get progress => total == 0 ? 0 : _known / total;

  void markKnown() {
    if (_queue.isEmpty) return;
    _queue.removeAt(0);
    _known++;
  }

  void markAgain() {
    if (_queue.isEmpty) return;
    _again++;
    // Còn một thẻ thì nó vẫn là thẻ kế tiếp; còn nhiều thì xuống cuối hàng.
    _queue.add(_queue.removeAt(0));
  }

  /// Học lại toàn bộ, trộn thứ tự mới.
  void restart() {
    _queue = List.of(_cards)..shuffle(_random);
    _known = 0;
    _again = 0;
  }
}
