import 'flashcard_deck.dart';

/// Một bộ trong danh sách xếp theo cây: con đứng ngay sau bộ chứa nó.
class FlashcardDeckNode {
  const FlashcardDeckNode({required this.deck, required this.path});

  final FlashcardDeck deck;

  /// Tên các bộ chứa bộ này, từ ngoài vào trong.
  final List<String> path;

  int get depth => path.length + 1;
}

/// Xếp danh sách phẳng thành cây. Bộ có cha không nằm trong danh sách thì coi
/// là bộ ngoài cùng.
List<FlashcardDeckNode> arrangeDecks(List<FlashcardDeck> decks) {
  final ids = {for (final deck in decks) deck.id};
  final nodes = <FlashcardDeckNode>[];
  void walk(String? parentId, List<String> path) {
    for (final deck in decks) {
      final parent = ids.contains(deck.parentId) ? deck.parentId : null;
      if (parent != parentId) continue;
      nodes.add(FlashcardDeckNode(deck: deck, path: path));
      walk(deck.id, [...path, deck.title]);
    }
  }

  walk(null, const []);
  return nodes;
}

/// Những bộ nhận được [deck] làm bộ con: không phải chính nó, bộ con của nó hay
/// bộ đang chứa nó, và còn đủ tầng. Cùng luật với `requireMovable` ở backend.
List<FlashcardDeckNode> moveTargets(FlashcardDeck deck, List<FlashcardDeck> decks) {
  final nodes = arrangeDecks(decks);
  final start = nodes.indexWhere((node) => node.deck.id == deck.id);
  if (start < 0) return const [];

  final depth = nodes[start].depth;
  final inside = [
    nodes[start],
    ...nodes.skip(start + 1).takeWhile((node) => node.depth > depth),
  ];
  final height = inside.fold(depth, (deepest, node) => node.depth > deepest ? node.depth : deepest) - depth + 1;
  return [
    for (final node in nodes)
      if (!inside.contains(node) &&
          node.deck.id != nodes[start].deck.parentId &&
          node.depth + height <= FlashcardDeck.maxDepth)
        node,
  ];
}
