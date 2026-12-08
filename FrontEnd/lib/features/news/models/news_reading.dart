import '../../../core/network/api_client.dart';

/// Một bài ở chế độ đọc (`GET /news/:id/reading`): tiêu đề và nội dung đã cắt
/// thành đoạn, cùng bảng tra những từ và chữ Hán bài dùng.
class NewsReading {
  const NewsReading({required this.title, required this.blocks, required this.words, required this.kanji});

  factory NewsReading.fromJson(Map<String, dynamic> json) {
    final words = <String, ReadingWord>{
      for (final MapEntry(:key, :value) in _map(json['words']).entries)
        if (value is Map<String, dynamic>) key: ReadingWord.fromJson(value),
    };
    final kanji = <String, ReadingKanji>{
      for (final MapEntry(:key, :value) in _map(json['kanji']).entries)
        if (value is Map<String, dynamic>) key: ReadingKanji.fromJson(value),
    };
    List<ReadingSegment> segments(Object? raw) => [
          for (final item in raw is List ? raw : const [])
            if (item is Map<String, dynamic>) ReadingSegment.fromJson(item, words: words, kanji: kanji),
        ];

    return NewsReading(
      title: segments(json['title']),
      blocks: [
        for (final item in json['blocks'] is List ? json['blocks'] as List : const [])
          if (item is Map<String, dynamic>) ReadingBlock.tryParse(item, segments),
      ].whereType<ReadingBlock>().toList(),
      words: words,
      kanji: kanji,
    );
  }

  final List<ReadingSegment> title;
  final List<ReadingBlock> blocks;
  final Map<String, ReadingWord> words;
  final Map<String, ReadingKanji> kanji;

  /// Không có khối chữ nào thì không có gì để tra: đọc bản HTML gốc.
  bool get hasText => blocks.any((block) => block is ReadingTextBlock);
}

Map<String, dynamic> _map(Object? raw) => raw is Map<String, dynamic> ? raw : const {};

/// Một đoạn chữ: từ có trong từ điển ([word]), chữ Hán đứng lẻ ([kanji]) hoặc
/// chữ thường. Đoạn trỏ tới mục không có trong bảng tra thì là chữ thường.
class ReadingSegment {
  const ReadingSegment(this.text, {this.word, this.kanji});

  factory ReadingSegment.fromJson(
    Map<String, dynamic> json, {
    required Map<String, ReadingWord> words,
    required Map<String, ReadingKanji> kanji,
  }) =>
      ReadingSegment(
        json['text'] as String? ?? '',
        word: words[json['word']],
        kanji: kanji[json['kanji']],
      );

  final String text;
  final ReadingWord? word;
  final ReadingKanji? kanji;

  bool get isLookup => word != null || kanji != null;
}

sealed class ReadingBlock {
  const ReadingBlock();

  static ReadingBlock? tryParse(
    Map<String, dynamic> json,
    List<ReadingSegment> Function(Object? raw) segments,
  ) =>
      switch (json['type']) {
        'heading' => ReadingTextBlock(segments(json['segments']), headingLevel: json['level'] as int? ?? 2),
        'paragraph' => ReadingTextBlock(segments(json['segments'])),
        'image' => switch (ApiClient.resolveAssetUrl(_text(json['src']))) {
            final String url => ReadingImage(url),
            null => null,
          },
        _ => null,
      };
}

/// Đoạn văn, hoặc tiêu đề mục khi có [headingLevel] (1–6).
class ReadingTextBlock extends ReadingBlock {
  const ReadingTextBlock(this.segments, {this.headingLevel});

  final List<ReadingSegment> segments;
  final int? headingLevel;

  bool get isHeading => headingLevel != null;
}

class ReadingImage extends ReadingBlock {
  const ReadingImage(this.url);

  final String url;
}

/// Một phần của mặt chữ và furigana đặt trên nó; phần kana thì [ruby] rỗng.
class RubyPart {
  const RubyPart(this.base, [this.ruby]);

  final String base;
  final String? ruby;
}

class ReadingMeaning {
  const ReadingMeaning({required this.id, required this.meaning});

  final String id;
  final String meaning;
}

/// Một mặt chữ trong từ điển của app. Mặt chữ có nhiều mục (đồng tự khác
/// nghĩa) thì [meanings] giữ tối đa ba; [id] là mục đầu, mục dùng để ôn.
class ReadingWord {
  const ReadingWord({
    required this.id,
    required this.word,
    required this.reading,
    required this.meanings,
    required this.ruby,
    this.hanviet,
    this.level,
  });

  factory ReadingWord.fromJson(Map<String, dynamic> json) {
    final word = json['word'] as String? ?? '';
    final ruby = [
      for (final part in json['ruby'] is List ? json['ruby'] as List : const [])
        if (part is Map<String, dynamic> && part['base'] is String)
          RubyPart(part['base'] as String, _text(part['ruby'])),
    ];
    return ReadingWord(
      id: json['id'] as String? ?? '',
      word: word,
      reading: json['reading'] as String? ?? '',
      hanviet: _text(json['hanviet']),
      level: _text(json['level']),
      meanings: [
        for (final item in json['meanings'] is List ? json['meanings'] as List : const [])
          if (item is Map<String, dynamic> && _text(item['meaning']) != null)
            ReadingMeaning(id: item['id'] as String? ?? '', meaning: _text(item['meaning'])!),
      ],
      ruby: ruby.isEmpty ? [RubyPart(word)] : ruby,
    );
  }

  final String id;
  final String word;

  /// Cách đọc bằng hiragana; rỗng khi từ điển chưa có.
  final String reading;
  final String? hanviet;
  final String? level;
  final List<ReadingMeaning> meanings;
  final List<RubyPart> ruby;

  bool get hasFurigana => ruby.any((part) => part.ruby != null);
}

class ReadingKanji {
  const ReadingKanji({required this.character, this.hanviet, this.meaning});

  factory ReadingKanji.fromJson(Map<String, dynamic> json) => ReadingKanji(
        character: json['character'] as String? ?? '',
        hanviet: _text(json['hanviet']),
        meaning: _text(json['meaning']),
      );

  final String character;
  final String? hanviet;
  final String? meaning;
}

String? _text(Object? raw) => raw is String && raw.trim().isNotEmpty ? raw.trim() : null;
