import 'kana.dart';

/// Chỗ học tiếp bảng chữ: loại chữ và hàng (chỉ số trong [kanaRows]).
typedef KanaResume = ({KanaScript script, int row});

/// Tiến độ thuộc mặt chữ: mỗi chữ (hiragana và katakana tính riêng) đếm số lần
/// đọc đúng **liên tiếp** khi luyện. Đúng [learnedStreak] lần liền là đã thuộc;
/// sai một lần thì đếm lại từ đầu — chữ vừa quên không còn xanh trên bảng.
class KanaProgress {
  const KanaProgress([this.streaks = const {}]);

  factory KanaProgress.fromJson(Object? json) => KanaProgress({
        if (json is Map)
          for (final MapEntry(:key, :value) in json.entries)
            if (value is num && value > 0) '$key': value.toInt(),
      });

  static const int learnedStreak = 2;

  final Map<String, int> streaks;

  Map<String, int> toJson() => streaks;

  bool isLearned(String character) => (streaks[character] ?? 0) >= learnedStreak;

  int learnedIn(Iterable<Kana> kana, KanaScript script) =>
      kana.where((item) => isLearned(item.of(script))).length;

  KanaProgress record(String character, {required bool correct}) => KanaProgress({
        for (final MapEntry(:key, :value) in streaks.entries)
          if (key != character) key: value,
        if (correct) character: (streaks[character] ?? 0) + 1,
      });

  /// Gộp hai bản tiến độ của cùng một người: mỗi chữ lấy lần đếm cao hơn.
  KanaProgress mergedWith(KanaProgress other) => KanaProgress({
        ...streaks,
        for (final MapEntry(:key, :value) in other.streaks.entries)
          if (value > (streaks[key] ?? 0)) key: value,
      });

  /// Đã thuộc ít nhất một chữ, hiragana hay katakana.
  bool get hasStarted => streaks.keys.any(isLearned);

  /// Hàng nên học tiếp: Hiragana trước, xong mới tới Katakana. Thuộc cả hai
  /// bảng thì `null`.
  KanaResume? resume() {
    for (final script in KanaScript.values) {
      final row = nextRow(script);
      if (row != null) return (script: script, row: kanaRows.indexOf(row));
    }
    return null;
  }

  /// Hàng nên luyện tiếp: hàng đầu tiên còn chữ chưa thuộc. Thuộc cả bảng thì
  /// `null`.
  KanaRow? nextRow(KanaScript script) {
    for (final row in kanaRows) {
      if (row.kana.any((kana) => !isLearned(kana.of(script)))) return row;
    }
    return null;
  }
}
