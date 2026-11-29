import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Offset;

import '../models/kanji_strokes.dart';
import '../models/stroke_matcher.dart';

/// Ba mức luyện viết, dễ tới khó — theo trình tự "tô → viết có gợi ý → tự
/// viết" của các app luyện chữ.
enum WritingMode {
  /// Chữ mẫu hiện mờ dưới ô, viết đè lên.
  trace,

  /// Không có chữ mẫu, chỉ chấm điểm đặt bút của nét kế tiếp.
  guided,

  /// Ô trống, tự nhớ mà viết.
  free,
}

/// Trạng thái một lượt luyện viết một chữ: đang ở nét nào, sai bao nhiêu lần,
/// có đang hiện gợi ý không.
///
/// Mỗi nét so với nét mẫu bằng [matchStroke]; sai [hintAfterMisses] lần liền ở
/// cùng một nét thì tự hiện nét mẫu (như Hanzi Writer), để người học không bị
/// kẹt.
class KanjiWritingProvider extends ChangeNotifier {
  KanjiWritingProvider({required this.strokes, WritingMode mode = WritingMode.trace}) : _mode = mode;

  final KanjiStrokes strokes;

  /// Sai liền bấy nhiêu lần ở một nét thì tự hiện gợi ý.
  static const int hintAfterMisses = 3;

  WritingMode _mode;
  int _done = 0;
  int _missesOnStroke = 0;
  int _totalMisses = 0;
  int _hintsUsed = 0;
  bool _hinting = false;
  StrokeVerdict? _lastVerdict;

  WritingMode get mode => _mode;

  /// Số nét đã viết đúng; cũng là chỉ số của nét đang chờ viết.
  int get done => _done;
  int get total => strokes.count;
  bool get isComplete => _done >= strokes.count;
  int get totalMisses => _totalMisses;
  int get hintsUsed => _hintsUsed;

  /// Đang hiện nét mẫu của nét kế tiếp.
  bool get isHinting => _hinting && !isComplete;

  /// Kết quả của nét vừa vẽ; `null` khi chưa vẽ nét nào ở lượt này.
  StrokeVerdict? get lastVerdict => _lastVerdict;

  /// Viết không sai nét nào và không xin gợi ý.
  bool get isPerfect => isComplete && _totalMisses == 0 && _hintsUsed == 0;

  /// So nét vừa vẽ ([points] trong khung 109 × 109) với nét đang chờ.
  StrokeVerdict submit(List<Offset> points) {
    if (isComplete) return StrokeVerdict.correct;
    final verdict = matchStroke(points, strokes.points[_done]);
    _lastVerdict = verdict;

    if (verdict == StrokeVerdict.correct) {
      _done++;
      _missesOnStroke = 0;
      _hinting = false;
    } else if (verdict != StrokeVerdict.tooShort) {
      _missesOnStroke++;
      _totalMisses++;
      if (_missesOnStroke >= hintAfterMisses && !_hinting) {
        _hinting = true;
        _hintsUsed++;
      }
    }
    notifyListeners();
    return verdict;
  }

  /// Người học tự xin gợi ý nét kế tiếp.
  void showHint() {
    if (isComplete || _hinting) return;
    _hinting = true;
    _hintsUsed++;
    notifyListeners();
  }

  /// Viết lại từ đầu, giữ chế độ.
  void restart() {
    _done = 0;
    _missesOnStroke = 0;
    _totalMisses = 0;
    _hintsUsed = 0;
    _hinting = false;
    _lastVerdict = null;
    notifyListeners();
  }

  /// Đổi chế độ thì bắt đầu lại, để điểm của lượt không lẫn hai mức khó.
  void setMode(WritingMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    restart();
  }
}
