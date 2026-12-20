import '../../../core/network/api_envelope.dart';

/// Một thẻ trong bộ: mặt trước là từ/câu hỏi, mặt sau là nghĩa/đáp án.
class FlashcardCard {
  const FlashcardCard({
    required this.id,
    required this.front,
    required this.back,
    this.frontSubtext,
    this.backSubtext,
  });

  final String id;
  final String front;
  final String back;
  final String? frontSubtext;
  final String? backSubtext;

  factory FlashcardCard.fromJson(JsonObject json) => FlashcardCard(
        id: json['_id'] as String? ?? '',
        front: json['front'] as String? ?? '',
        back: json['back'] as String? ?? '',
        frontSubtext: _nonEmpty(json['front_subtext']),
        backSubtext: _nonEmpty(json['back_subtext']),
      );
}

/// Tên và id của một bộ trên đường dẫn "Bài 28 › Từ vựng".
class FlashcardDeckRef {
  const FlashcardDeckRef({required this.id, required this.title});

  final String id;
  final String title;
}

/// Bộ thẻ tự tạo của người học (kiểu "set" của Quizlet).
class FlashcardDeck {
  const FlashcardDeck({
    required this.id,
    required this.title,
    this.description,
    this.cards = const [],
    this.isPublic = false,
    this.category = 'custom',
    this.level,
    this.studyCount = 0,
    this.parentId,
    this.path = const [],
    this.children = const [],
    this.deckCount = 0,
    int? totalCards,
    int? treeCardCount,
  })  : _totalCards = totalCards,
        _treeCardCount = treeCardCount;

  /// Số tầng lồng tối đa, khớp `MAX_DEPTH` trong `flashcard.tree.js` ở backend.
  static const maxDepth = 3;

  final String id;
  final String title;
  final String? description;
  final List<FlashcardCard> cards;
  final bool isPublic;
  final String category;
  final String? level;
  final int studyCount;

  /// Bộ chứa bộ này; `null` là bộ ngoài cùng.
  final String? parentId;

  /// Các bộ chứa bộ này, từ ngoài vào trong. Chỉ có ở chi tiết.
  final List<FlashcardDeckRef> path;

  /// Bộ con trực tiếp, không kèm thẻ. Chỉ có ở chi tiết.
  final List<FlashcardDeck> children;

  /// Số bộ con ở mọi tầng bên trong.
  final int deckCount;

  final int? _totalCards;
  final int? _treeCardCount;

  /// Thẻ nằm ngay trong bộ này.
  int get cardCount => cards.isEmpty ? _totalCards ?? 0 : cards.length;

  /// Thẻ của bộ này và mọi bộ con: số thẻ khi bấm "Học".
  int get treeCardCount => _treeCardCount ?? cardCount;

  /// Còn tầng để thêm bộ con.
  bool get canHaveChildren => path.length + 1 < maxDepth;

  factory FlashcardDeck.fromJson(JsonObject json) => FlashcardDeck(
        id: json['_id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        description: _nonEmpty(json['description']),
        cards: [
          for (final card in json['cards'] as List? ?? const [])
            if (card is Map) FlashcardCard.fromJson(Map<String, dynamic>.from(card)),
        ],
        isPublic: json['is_public'] as bool? ?? false,
        category: json['category'] as String? ?? 'custom',
        level: json['level'] as String?,
        studyCount: (json['study_count'] as num?)?.toInt() ?? 0,
        parentId: _nonEmpty(json['parent']),
        path: [
          for (final deck in json['path'] as List? ?? const [])
            if (deck is Map) FlashcardDeckRef(id: deck['_id'] as String? ?? '', title: deck['title'] as String? ?? ''),
        ],
        children: [
          for (final deck in json['children'] as List? ?? const [])
            if (deck is Map) FlashcardDeck.fromJson(Map<String, dynamic>.from(deck)),
        ],
        deckCount: (json['deck_count'] as num?)?.toInt() ?? 0,
        totalCards: (json['total_cards'] as num?)?.toInt(),
        treeCardCount: (json['tree_cards'] as num?)?.toInt(),
      );
}

/// Bộ thẻ mới người dùng nhập ở form tạo bộ.
class FlashcardDeckDraft {
  const FlashcardDeckDraft({
    required this.title,
    this.description = '',
    this.isPublic = false,
    this.category = 'custom',
    this.level,
    this.parentId,
  });

  final String title;
  final String description;
  final bool isPublic;
  final String category;
  final String? level;

  /// Tạo làm bộ con của bộ này.
  final String? parentId;

  JsonObject toJson() => {
        'title': title,
        'description': description,
        'is_public': isPublic,
        'category': category,
        if (level != null) 'level': level,
        if (parentId != null) 'parent': parentId,
      };
}

/// Nội dung một thẻ; thêm và sửa gửi cùng hình dạng. Phụ đề `null` là không có
/// (khi sửa thì xoá phụ đề cũ).
class FlashcardCardDraft {
  const FlashcardCardDraft({required this.front, required this.back, this.frontSubtext, this.backSubtext});

  final String front;
  final String back;
  final String? frontSubtext;
  final String? backSubtext;

  JsonObject toJson() => {'front': front, 'back': back, 'front_subtext': frontSubtext, 'back_subtext': backSubtext};
}

String? _nonEmpty(Object? value) => value is String && value.isNotEmpty ? value : null;
