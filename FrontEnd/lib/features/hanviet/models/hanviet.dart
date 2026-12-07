/// Một từ cùng gốc Hán Việt với một chữ Kanji: 政治 — CHÍNH TRỊ — chính trị.
class HanvietWord {
  const HanvietWord({
    required this.id,
    required this.word,
    required this.reading,
    required this.hanviet,
    required this.meaning,
    this.level,
  });

  factory HanvietWord.fromJson(Map<String, dynamic> json) => HanvietWord(
        id: json['id']?.toString() ?? '',
        word: json['word']?.toString() ?? '',
        reading: json['reading']?.toString() ?? '',
        hanviet: json['hanviet']?.toString() ?? '',
        meaning: json['meaning']?.toString() ?? '',
        level: json['level']?.toString(),
      );

  final String id;
  final String word;
  final String reading;
  final String hanviet;
  final String meaning;
  final String? level;
}

/// "Bẫy Hán Việt": đọc theo âm Hán Việt ra [literal], nhưng nghĩa thật là
/// [meaning] — 勉強 (MIỄN CƯỠNG) là "học", không phải "miễn cưỡng".
class HanvietTrap {
  const HanvietTrap({
    required this.word,
    required this.reading,
    required this.hanviet,
    required this.literal,
    required this.meaning,
    required this.level,
  });

  factory HanvietTrap.fromJson(Map<String, dynamic> json) => HanvietTrap(
        word: json['word']?.toString() ?? '',
        reading: json['reading']?.toString() ?? '',
        hanviet: json['hanviet']?.toString() ?? '',
        literal: json['literal']?.toString() ?? '',
        meaning: json['meaning']?.toString() ?? '',
        level: json['level']?.toString() ?? '',
      );

  final String word;
  final String reading;
  final String hanviet;
  final String literal;
  final String meaning;
  final String level;
}

/// Họ từ của một chữ Kanji: các từ cùng gốc và các bẫy chứa chữ đó.
class KanjiFamily {
  const KanjiFamily({
    required this.character,
    required this.hanviet,
    required this.words,
    required this.traps,
  });

  factory KanjiFamily.fromJson(Map<String, dynamic> json) {
    final kanji = Map<String, dynamic>.from(json['kanji'] as Map? ?? const {});
    return KanjiFamily(
      character: kanji['character']?.toString() ?? '',
      hanviet: kanji['hanviet']?.toString() ?? '',
      words: [
        for (final item in (json['words'] as List? ?? const []).whereType<Map>())
          HanvietWord.fromJson(Map<String, dynamic>.from(item)),
      ],
      traps: [
        for (final item in (json['traps'] as List? ?? const []).whereType<Map>())
          HanvietTrap.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }

  final String character;
  final String hanviet;
  final List<HanvietWord> words;
  final List<HanvietTrap> traps;

  bool get isEmpty => words.isEmpty && traps.isEmpty;
}

/// Một câu của trò "đoán nghĩa qua Hán Việt". Đáp án đi kèm câu hỏi: đây là
/// trò tự luyện không chấm điểm ở server, chấm ngay trên máy cho nhanh.
class HanvietQuestion {
  const HanvietQuestion({
    required this.id,
    required this.word,
    required this.reading,
    required this.hanviet,
    required this.isTrap,
    required this.choices,
    required this.answer,
    required this.explanation,
  });

  factory HanvietQuestion.fromJson(Map<String, dynamic> json) => HanvietQuestion(
        id: json['id']?.toString() ?? '',
        word: json['word']?.toString() ?? '',
        reading: json['reading']?.toString() ?? '',
        hanviet: json['hanviet']?.toString() ?? '',
        isTrap: json['trap'] == true,
        choices: [for (final choice in json['choices'] as List? ?? const []) choice.toString()],
        answer: (json['answer'] as num?)?.toInt() ?? 0,
        explanation: json['explanation']?.toString() ?? '',
      );

  /// Mã từ vựng để đưa vào lịch ôn; `null` với câu bẫy — bẫy lấy từ danh sách
  /// riêng, không phải một từ trong kho từ vựng.
  String? get vocabularyId => isTrap || id.isEmpty ? null : id;

  final String id;
  final String word;
  final String reading;
  final String hanviet;
  final bool isTrap;
  final List<String> choices;
  final int answer;
  final String explanation;
}
