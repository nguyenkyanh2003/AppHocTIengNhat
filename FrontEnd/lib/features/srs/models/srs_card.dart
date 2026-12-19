import '../../exercise/models/exercise.dart';
import '../../kanji/models/kanji.dart';
import '../../vocabulary/models/vocabulary.dart';
import 'srs_progress.dart';

/// Nội dung để vẽ hai mặt thẻ — mỗi loại thẻ một kiểu, nên màn ôn `switch`
/// đủ mọi loại và trình biên dịch báo ngay khi có loại mới.
sealed class SrsItem {
  const SrsItem();

  factory SrsItem.fromJson(String itemType, Map<String, dynamic> json) => switch (itemType) {
        SrsProgress.itemTypeKanji => SrsKanjiItem(Kanji.fromJson(json)),
        SrsProgress.itemTypeExerciseQuestion => SrsQuestionItem(
            Question.fromJson(json),
            level: json['level'] as String?,
            exerciseTitle: json['exercise_title'] as String? ?? '',
          ),
        _ => SrsVocabularyItem(Vocabulary.fromJson(json)),
      };

  String? get level;
}

final class SrsVocabularyItem extends SrsItem {
  const SrsVocabularyItem(this.vocabulary);

  final Vocabulary vocabulary;

  @override
  String? get level => vocabulary.level;
}

final class SrsKanjiItem extends SrsItem {
  const SrsKanjiItem(this.kanji);

  final Kanji kanji;

  @override
  String? get level => kanji.level;
}

/// Một câu đã làm sai ở Bài tập, kèm tên bài tập nó thuộc về.
final class SrsQuestionItem extends SrsItem {
  const SrsQuestionItem(this.question, {this.level, this.exerciseTitle = ''});

  final Question question;
  final String exerciseTitle;

  @override
  final String? level;
}

/// Một thẻ đến hạn: tiến độ kèm nội dung để vẽ hai mặt.
///
/// Nội dung đã bị xoá thì [item] là `null` và [unavailable] là `true`: thẻ vẫn
/// hiện để người học bỏ qua hoặc xoá tiến độ, nhưng không trả lời được.
class SrsCard {
  const SrsCard({
    required this.progress,
    required this.item,
    required this.unavailable,
  });

  factory SrsCard.fromJson(Map<String, dynamic> json) {
    final progress = SrsProgress.fromJson(json);
    final item = json['item'];
    return SrsCard(
      progress: progress,
      item: item is Map
          ? SrsItem.fromJson(progress.itemType, Map<String, dynamic>.from(item))
          : null,
      unavailable: json['unavailable'] as bool? ?? item == null,
    );
  }

  final SrsProgress progress;
  final SrsItem? item;
  final bool unavailable;

  String get itemId => progress.itemId;
  String get itemType => progress.itemType;

  SrsCard copyWith({SrsProgress? progress, bool? unavailable}) => SrsCard(
        progress: progress ?? this.progress,
        item: item,
        unavailable: unavailable ?? this.unavailable,
      );
}

/// Một đợt thẻ đến hạn. Không có `page`: luồng ôn lấy lại đợt đầu kèm danh
/// sách loại trừ thay vì lật trang (spec SRS §3.4).
class SrsBatch {
  const SrsBatch({required this.cards, required this.limit});

  final List<SrsCard> cards;
  final int limit;
}

/// Phân bố thẻ theo hộp; [byBox] luôn đủ khoá 1–5.
class SrsStats {
  const SrsStats({
    required this.totalCards,
    required this.dueCount,
    required this.byBox,
    this.forecast = const SrsForecast(),
  });

  factory SrsStats.fromJson(Map<String, dynamic> json) {
    final raw = Map<String, dynamic>.from(json['by_box'] as Map? ?? const {});
    return SrsStats(
      totalCards: json['total_cards'] as int? ?? 0,
      dueCount: json['due_count'] as int? ?? 0,
      byBox: {
        for (var box = 1; box <= SrsProgress.maxBox; box++)
          box: raw['$box'] as int? ?? 0,
      },
      forecast: SrsForecast.fromJson(json['forecast']),
    );
  }

  final int totalCards;
  final int dueCount;
  final Map<int, int> byBox;

  /// Lịch ôn sắp tới; server cũ không gửi thì rỗng.
  final SrsForecast forecast;
}

/// Dự báo ôn: thẻ sẽ đến hạn trong 24 giờ tới và theo từng ngày của tuần tới.
///
/// Ngày tính theo giờ Việt Nam ở server; ngày đầu là hôm nay và gồm cả thẻ
/// đang quá hạn.
class SrsForecast {
  const SrsForecast({this.next24h = 0, this.days = const []});

  factory SrsForecast.fromJson(Object? json) {
    if (json is! Map) return const SrsForecast();
    return SrsForecast(
      next24h: (json['next_24h'] as num?)?.toInt() ?? 0,
      days: [
        for (final day in json['days'] as List? ?? const [])
          if (day is Map)
            if (DateTime.tryParse('${day['date']}') case final date?)
              (date: DateTime(date.year, date.month, date.day), count: (day['count'] as num?)?.toInt() ?? 0),
      ],
    );
  }

  /// Thẻ chưa đến hạn bây giờ mà sẽ đến hạn trong 24 giờ tới.
  final int next24h;

  final List<({DateTime date, int count})> days;

  /// Không có thẻ nào trong cả tuần tới — không có gì để vẽ.
  bool get isEmpty => next24h == 0 && days.every((day) => day.count == 0);
}
