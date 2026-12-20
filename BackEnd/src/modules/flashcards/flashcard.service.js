import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { flashcardRepository } from './flashcard.repository.js';
import { createDeckTree, MAX_DEPTH } from './flashcard.tree.js';

/** Bộ riêng của người khác cũng là "không tìm thấy": không lộ việc id đó có tồn tại. */
const deckNotFound = () => ApiError.notFound('Không tìm thấy bộ thẻ.');

const found = (deck) => {
  if (!deck) throw deckNotFound();
  return deck;
};

/**
 * Bộ thẻ tự tạo kiểu Quizlet: chỉ chủ bộ được sửa; bộ công khai thì ai cũng
 * xem và học được. Bộ lồng trong bộ tối đa [MAX_DEPTH] tầng.
 */
export const createFlashcardService = ({ repository }) => {
  /** Người khác chỉ thấy những bộ con cũng để công khai. */
  const treeFor = async (deck, userId) => createDeckTree(
    await repository.findOutline({ userId: deck.user, publicOnly: String(deck.user) !== String(userId) }),
  );

  /** Bộ kèm vị trí trong cây; mọi lệnh ghi cũng trả dạng này để màn chi tiết vẽ lại một lần. */
  const present = async (deck, userId) => {
    const tree = await treeFor(deck, userId);
    return {
      ...deck,
      ...tree.totals(deck._id),
      path: tree.ancestors(deck._id).map(({ _id, title }) => ({ _id, title })),
      children: tree.childrenOf(deck._id).map((child) => ({ ...child, ...tree.totals(child._id) })),
    };
  };

  /** Đặt bộ cao [height] tầng vào [parent]: bộ cha phải của mình và còn đủ tầng. */
  const requireRoom = (tree, parent, height) => {
    if (!tree.has(parent)) throw ApiError.notFound('Không tìm thấy bộ thẻ cha.');
    if (tree.depth(parent) + height > MAX_DEPTH) {
      throw ApiError.badRequest(`Bộ thẻ chỉ lồng được tối đa ${MAX_DEPTH} tầng.`);
    }
  };

  const requireMovable = async ({ userId, id, parent }) => {
    const tree = createDeckTree(await repository.findOutline({ userId }));
    if (!tree.has(id)) throw deckNotFound();
    const inside = [id, ...tree.descendants(id).map((node) => node._id)].map(String);
    if (inside.includes(String(parent))) {
      throw ApiError.badRequest('Không chuyển được bộ thẻ vào chính nó hay vào bộ con của nó.');
    }
    requireRoom(tree, parent, tree.height(id));
  };

  /** Lệnh trên thẻ không khớp gì: báo đúng là thiếu bộ hay thiếu thẻ. */
  const cardMissing = async ({ deckId, userId }) => {
    if (!(await repository.findOwned({ id: deckId, userId }))) throw deckNotFound();
    throw ApiError.notFound('Không tìm thấy thẻ.');
  };

  return {
    /** Chỉ bộ ngoài cùng; bộ con xem trong bộ chứa nó. */
    async listMine({ userId, page, limit }) {
      const tree = createDeckTree(await repository.findOutline({ userId }));
      const ids = tree.roots().map((node) => node._id);
      const decks = await repository.findPage({ ids, skip: toSkip({ page, limit }), limit });
      return { items: decks.map((deck) => ({ ...deck, ...tree.totals(deck._id) })), total: ids.length, page, limit };
    },

    /** Mọi bộ của mình dạng phẳng, để chọn nơi chuyển bộ hay lưu thẻ vào. */
    outline({ userId }) {
      return repository.findOutline({ userId });
    },

    async detail({ userId, id }) {
      return present(found(await repository.findVisible({ id, userId })), userId);
    },

    /** Bộ kèm thẻ của cả các bộ con, để học một lượt. */
    async studyDeck({ userId, id }) {
      const deck = found(await repository.findVisible({ id, userId }));
      const inside = (await treeFor(deck, userId)).descendants(id).map((node) => String(node._id));
      if (inside.length === 0) return deck;
      const cardsOf = new Map((await repository.findCards(inside)).map((child) => [String(child._id), child.cards]));
      return { ...deck, cards: [...deck.cards, ...inside.flatMap((child) => cardsOf.get(child) ?? [])] };
    },

    async createDeck({ userId, input }) {
      if (input.parent) requireRoom(createDeckTree(await repository.findOutline({ userId })), input.parent, 1);
      return present(await repository.create({ ...input, user: userId }), userId);
    },

    async updateDeck({ userId, id, changes }) {
      if (changes.parent) await requireMovable({ userId, id, parent: changes.parent });
      return present(found(await repository.updateOwned({ id, userId, set: changes })), userId);
    },

    /** Xoá cả các bộ con; app đã hỏi lại và nói rõ số bộ, số thẻ. */
    async removeDeck({ userId, id }) {
      const tree = createDeckTree(await repository.findOutline({ userId }));
      if (!tree.has(id)) throw deckNotFound();
      await repository.deleteOwned({ ids: [id, ...tree.descendants(id).map((node) => node._id)], userId });
    },

    async addCard({ userId, deckId, card }) {
      return present(found(await repository.pushCard({ id: deckId, userId, card })), userId);
    },

    async updateCard({ userId, deckId, cardId, changes }) {
      const deck = await repository.updateCard({ id: deckId, userId, cardId, changes });
      return deck ? present(deck, userId) : cardMissing({ deckId, userId });
    },

    async removeCard({ userId, deckId, cardId }) {
      const deck = await repository.pullCard({ id: deckId, userId, cardId });
      return deck ? present(deck, userId) : cardMissing({ deckId, userId });
    },

    async recordStudy({ userId, id }) {
      const { study_count: studyCount } = found(await repository.countStudy({ id, userId }));
      return { study_count: studyCount };
    },
  };
};

export const flashcardService = createFlashcardService({ repository: flashcardRepository });
