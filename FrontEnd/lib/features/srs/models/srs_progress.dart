/// Tiến độ ôn một thẻ (từ vựng, Kanji hay câu sai), đúng như server trả (spec SRS §3.3).
///
/// Client không tự tính lịch: [nextReview] là giá trị nguyên vẹn của server,
/// và được gửi lại nguyên vẹn làm `expected_next_review` khi trả lời hay đặt
/// lại — để một request cũ gửi muộn không áp vào kỳ ôn mới.
class SrsProgress {
  const SrsProgress({
    required this.id,
    required this.itemId,
    required this.itemType,
    required this.box,
    required this.nextReview,
    required this.streak,
  });

  factory SrsProgress.fromJson(Map<String, dynamic> json) => SrsProgress(
        id: json['_id'] as String? ?? '',
        itemId: json['item_id'] as String? ?? '',
        itemType: json['item_type'] as String? ?? itemTypeVocabulary,
        box: json['box'] as int? ?? 1,
        nextReview: DateTime.parse(json['next_review'] as String).toUtc(),
        streak: json['streak'] as int? ?? 0,
      );

  /// Các loại thẻ server nhận (spec Kanji SRS §2); mọi loại dùng chung lịch.
  static const itemTypeVocabulary = 'Vocabulary';
  static const itemTypeKanji = 'Kanji';

  /// Một câu làm sai ở Bài tập; `itemId` là mã câu hỏi, không phải mã bài tập.
  static const itemTypeExerciseQuestion = 'ExerciseQuestion';

  static const int maxBox = 5;

  /// Số ngày chờ tới lần ôn sau, theo hộp mới — bản sao của
  /// `BOX_INTERVAL_IN_DAYS` trong `BackEnd/src/modules/srs/srs-scheduling.js`
  /// (`test/srs_interval_preview_test.dart` giữ hai bảng khớp nhau).
  ///
  /// Chỉ dùng để *báo trước* trên nút chấm. Lịch thật vẫn do server tính khi
  /// nhận câu trả lời; client không gửi số ngày nào lên.
  static const Map<int, int> intervalDaysByBox = {1: 1, 2: 3, 3: 7, 4: 14, 5: 30};

  int get _safeBox => box.clamp(1, maxBox);

  /// Số ngày tới lần gặp lại nếu lượt này chấm "Nhớ": lên một hộp, tối đa hộp cuối.
  int get daysIfRemembered => intervalDaysByBox[(_safeBox + 1).clamp(1, maxBox)]!;

  /// Số ngày tới lần gặp lại nếu chấm "Chưa nhớ": về hộp 1.
  int get daysIfForgotten => intervalDaysByBox[1]!;

  final String id;
  final String itemId;
  final String itemType;

  /// Hộp Leitner 1–5.
  final int box;

  /// Luôn ở UTC, để khi gửi lại ra đúng chuỗi server đã phát.
  final DateTime nextReview;

  /// Số lần nhớ liên tiếp của riêng thẻ này (khác chuỗi ngày học).
  final int streak;

  bool isDueAt(DateTime now) => !nextReview.isAfter(now.toUtc());
}
