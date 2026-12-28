import { database } from '../../shared/db/database.js';
import { flashcardDecks, flashcards } from '../../shared/db/tables.js';
import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';

const OUTLINE_FIELDS = ['title', 'description', 'level', 'parent', 'study_count', 'updated_at'];
const DECK_ID = flashcardDecks.column('_id');

const readCard = (row) => {
  const { deck, ...card } = flashcards.fromRow(row);
  return card;
};

/**
 * Mọi truy vấn MySQL của bộ thẻ. Thẻ là bảng riêng nhưng luôn trả kèm trong bộ (`cards`), và
 * `total_cards` đếm từ bảng thẻ nên không bao giờ lệch.
 *
 * Người dùng sửa được bộ của chính họ; xem được bộ của mình và bộ người khác để công khai.
 */
export const createFlashcardRepository = ({ db = database, unitOfWork = defaultUnitOfWork } = {}) => {
  const decks = (session) => db.on(session)(flashcardDecks.name);
  const owned = ({ id, userId }) => decks().where({ id, user_id: userId });
  const visible = ({ id, userId }) => decks().where({ id })
    .where((allowed) => allowed.where({ user_id: userId }).orWhere({ is_public: true }));

  const cardsOf = async (deckIds) => {
    const rows = await db.on()(flashcards.name).whereIn('deck_id', deckIds).orderBy(['position', 'id']);
    return Map.groupBy(rows, (row) => row.deck_id);
  };

  const withCards = async (rows) => {
    const cards = await cardsOf(rows.map((row) => row.id));
    return rows.map((row) => {
      const own = (cards.get(row.id) ?? []).map(readCard);
      return { ...flashcardDecks.fromRow(row), cards: own, total_cards: own.length };
    });
  };

  const findOne = async (query) => (await withCards(await query.limit(1)))[0] ?? null;

  /**
   * Sửa thẻ trong giao dịch: giữ dòng của bộ trước, nên hai lần thêm thẻ cùng lúc không nhận
   * cùng một vị trí. [change] nhận truy vấn trên bảng thẻ, trả số thẻ đã đổi. Không có thẻ
   * cần sửa, hoặc bộ không phải của người dùng, thì kết quả là `null`.
   */
  const changeCards = async (key, change) => {
    const done = await unitOfWork.run(async ({ session }) => {
      const own = await decks(session).where({ id: key.id, user_id: key.userId }).forUpdate().first('id');
      if (!own || !(await change(session(flashcards.name)))) return false;
      await decks(session).where({ id: key.id }).update({ updated_at: new Date() });
      return true;
    });
    return done ? findOne(owned(key)) : null;
  };

  return {
    /** Mọi bộ của một người, không kèm thẻ, để dựng cây. */
    async findOutline({ userId, publicOnly = false }) {
      const rows = await decks()
        .select(flashcardDecks.columns(OUTLINE_FIELDS))
        .select({ total_cards: db.on()(flashcards.name).count('*').where(flashcards.column('deck'), db.on().ref(DECK_ID)) })
        .where(flashcardDecks.matching({ user: userId, is_public: publicOnly ? true : undefined }))
        .orderBy('id');
      return rows.map((row) => ({ ...flashcardDecks.fromRow(row), total_cards: row.total_cards }));
    },

    async findCards(ids) {
      const cards = await cardsOf(ids);
      return ids.map((id) => ({ _id: id, cards: (cards.get(id) ?? []).map(readCard) }));
    },

    async findPage({ ids, skip, limit }) {
      return withCards(await decks().whereIn('id', ids)
        .orderBy([{ column: 'updated_at', order: 'desc' }, { column: 'id', order: 'desc' }]).offset(skip).limit(limit));
    },

    findVisible: (key) => findOne(visible(key)),
    findOwned: (key) => findOne(owned(key)),

    async create(doc) {
      const now = new Date();
      const row = flashcardDecks.newRow({ ...doc, created_at: now, updated_at: now });
      await decks().insert(row);
      return findOne(decks().where({ id: row.id }));
    },

    async updateOwned({ set, ...key }) {
      return (await owned(key).update(flashcardDecks.changes({ ...set, updated_at: new Date() }))) ? findOne(owned(key)) : null;
    },

    deleteOwned({ ids, userId }) {
      return decks().whereIn('id', ids).where({ user_id: userId }).delete();
    },

    /** Thẻ mới nằm cuối bộ. */
    pushCard({ card, ...key }) {
      return changeCards(key, async (cards) => {
        const [{ last }] = await cards.clone().where({ deck_id: key.id }).max({ last: 'position' });
        await cards.insert(flashcards.newRow({ ...card, deck: key.id, order: last === null ? 0 : last + 1, created_at: new Date() }));
        return 1;
      });
    },

    /** `null` khi bộ không phải của người dùng hoặc không có thẻ đó. */
    updateCard({ cardId, changes, ...key }) {
      return changeCards(key, (cards) => cards.where({ id: cardId, deck_id: key.id }).update(flashcards.changes(changes)));
    },

    pullCard({ cardId, ...key }) {
      return changeCards(key, (cards) => cards.where({ id: cardId, deck_id: key.id }).delete());
    },

    /** Bộ vừa học lên đầu danh sách, như bộ vừa sửa. */
    async countStudy(key) {
      await visible(key).update({ updated_at: new Date() }).increment('study_count', 1);
      const row = await visible(key).first('study_count');
      return row ? { study_count: row.study_count } : null;
    },
  };
};

export const flashcardRepository = createFlashcardRepository();
