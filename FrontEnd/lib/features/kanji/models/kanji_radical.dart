import '../../../core/network/api_envelope.dart';

/// Một bộ thủ Khang Hy (1–214): chữ bộ, tên Hán Việt, nghĩa, dạng biến thể khi
/// làm thành phần (氵 của 水), và số chữ thuộc bộ trong cấp đang xem.
class KanjiRadical {
  const KanjiRadical({
    required this.number,
    required this.character,
    required this.name,
    required this.meaning,
    this.variant,
    this.count = 0,
  });

  final int number;
  final String character;
  final String name;
  final String meaning;
  final String? variant;

  /// Số chữ thuộc bộ; `0` khi bộ đi kèm một chữ (chi tiết Kanji) chứ không từ
  /// danh sách bộ thủ.
  final int count;

  /// "水 (氵)" — có dạng biến thể thì ghi kèm, vì trong chữ thường gặp dạng đó.
  String get glyphs => variant == null ? character : '$character ($variant)';

  static KanjiRadical? maybeFromJson(Object? json) =>
      json is Map ? KanjiRadical.fromJson(Map<String, dynamic>.from(json)) : null;

  factory KanjiRadical.fromJson(JsonObject json) => KanjiRadical(
        number: (json['number'] as num?)?.toInt() ?? 0,
        character: json['character'] as String? ?? '',
        name: json['name'] as String? ?? '',
        meaning: json['meaning'] as String? ?? '',
        variant: json['variant'] as String?,
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}
