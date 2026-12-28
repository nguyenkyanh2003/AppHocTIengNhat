import { database } from '../../shared/db/database.js';
import { exerciseQuestions, exercises, kanjis, srsCards, vocabularies } from '../../shared/db/tables.js';
import { exerciseQuestionRepository } from '../exercise/exercise-question.repository.js';
import { vietnamDay } from '../streaks/streak-day.sql.js';

/**
 * Truy cập dữ liệu tiến độ ôn tập.
 *
 * Các module khác (vocabulary, kanji) đi qua repository này thay vì tự query bảng
 * `srs_cards`, để hình dạng dữ liệu SRS chỉ được biết ở một chỗ. Ngoài bảng đó,
 * repository chỉ đọc nội dung cần để vẽ hai mặt thẻ.
 *
 * Mọi truy vấn đều lọc theo `user`: không có hàm nào đọc hay ghi tiến độ chỉ bằng
 * `_id`, nên không đường nào chạm được thẻ của người khác.
 */

/**
 * Mỗi loại thẻ có một khoá ngoại riêng tới nội dung của nó. Ngoài repository, thẻ vẫn là
 * cặp (`item_type`, `item_id`): service không cần biết dữ liệu nằm ở cột nào.
 */
const ITEM_FIELD = Object.freeze({ Vocabulary: 'vocabulary', Kanji: 'kanji', ExerciseQuestion: 'question' });

const VOCABULARY_FIELDS = ['word', 'hiragana', 'meaning', 'hanviet', 'level', 'examples', 'audio_url', 'image_url', 'usage_context'];
const KANJI_FIELDS = ['character', 'hanviet', 'onyomi', 'kunyomi', 'meaning', 'level', 'examples'];

const itemField = (itemType) => {
  if (!Object.hasOwn(ITEM_FIELD, itemType)) throw new RangeError(`Chưa hỗ trợ nội dung SRS loại ${itemType}.`);
  return ITEM_FIELD[itemType];
};

const readCard = (row) => {
  if (!row) return null;
  const { vocabulary, kanji, question, ...card } = srsCards.fromRow(row);
  return { ...card, item_id: vocabulary ?? kanji ?? question };
};

const ownCard = ({ userId, itemId, itemType }) => srsCards.matching({ user: userId, [itemField(itemType)]: itemId });

/** Thẻ của một người; không truyền loại nghĩa là mọi loại. */
const ownCards = ({ userId, itemType }) => srsCards.matching({ user: userId, item_type: itemType });

export const createSrsRepository = ({ db = database, questions = exerciseQuestionRepository } = {}) => {
  const cards = (session) => db.on(session)(srsCards.name);

  const findProgress = async ({ userId, itemId, itemType, session }) =>
    readCard(await cards(session).where(ownCard({ userId, itemId, itemType })).first());

  /**
   * Thêm thẻ; thẻ đã có thì giữ nguyên lịch. Trả mã các thẻ vừa thử thêm: mã nào có trong
   * bảng sau lệnh này thì đúng là thẻ mới.
   */
  const insertMissing = async ({ userId, itemIds, itemType, initial }) => {
    const rows = itemIds.map((itemId) =>
      srsCards.newRow({ user: userId, item_type: itemType, [itemField(itemType)]: itemId, ...initial }));
    await cards().insert(rows).onConflict().merge(['user_id']);
    return rows.map((row) => row.id);
  };

  const countWhere = async (...conditions) => {
    const query = cards().count({ total: '*' });
    for (const condition of conditions) query.where(...condition);
    const [{ total }] = await query;
    return total;
  };

  return {
    /** Danh sách id item mà user đã học. */
    findLearnedItemIds({ userId, itemType }) {
      return cards().where(ownCards({ userId, itemType })).pluck(srsCards.column(itemField(itemType)));
    },

    findProgress,

    /**
     * Tạo tiến độ nếu chưa có, trả tiến độ đã có nếu có — kể cả khi hai request đánh dấu
     * cùng lúc: khoá duy nhất chỉ cho một bên tạo, bên kia đọc lại đúng thẻ đó (spec SRS §3.3).
     */
    async ensureProgress({ userId, itemId, itemType, initial: { box, streak, next_review } }) {
      const existing = await findProgress({ userId, itemId, itemType });
      if (existing) return { progress: existing, created: false };

      const [id] = await insertMissing({ userId, itemIds: [itemId], itemType, initial: { box, streak, next_review } });
      const progress = await findProgress({ userId, itemId, itemType });
      return { progress, created: progress?._id === id };
    },

    /** Như [ensureProgress] cho nhiều nội dung cùng loại, trong một lệnh. Trả số thẻ **mới** tạo. */
    async ensureManyProgress(input) {
      if (input.itemIds.length === 0) return 0;
      return countWhere([srsCards.matching({ _id: await insertMissing(input) })]);
    },

    /**
     * Một đợt thẻ đến hạn, hạn sớm nhất trước.
     *
     * Loại trừ nằm **trong** truy vấn, trước sort/limit: lọc ở client sau khi nhận thì N
     * thẻ vừa bỏ qua có thể chiếm hết đợt và chặn mọi thẻ phía sau. `id` là khoá phụ để hai
     * thẻ cùng hạn luôn ra cùng thứ tự (spec §3.4).
     */
    async findDueBatch({ userId, itemType, now, excludeCardIds = [], limit }) {
      const rows = await cards()
        .where(ownCards({ userId, itemType }))
        .where('next_review', '<=', now)
        .whereNotIn('id', excludeCardIds)
        .orderBy(['next_review', 'id'])
        .limit(limit);
      return rows.map(readCard);
    },

    countDue({ userId, itemType, now }) {
      return countWhere([ownCards({ userId, itemType })], ['next_review', '<=', now]);
    },

    /** Số thẻ đến hạn của từng loại, dạng `[{ _id: item_type, count }]`. */
    countDueByType({ userId, now }) {
      return cards().where(ownCards({ userId })).where('next_review', '<=', now)
        .select({ _id: 'item_type' }).count({ count: '*' }).groupBy('item_type');
    },

    /**
     * Số thẻ đến hạn trước [until], gộp theo ngày lịch Việt Nam, dạng
     * `[{ _id: 'YYYY-MM-DD', count }]`. Thẻ quá hạn mang ngày cũ của nó; service dồn chúng
     * vào hôm nay.
     */
    countDueByDay({ userId, itemType, until }) {
      return cards().where(ownCards({ userId, itemType })).where('next_review', '<', until)
        .select({ _id: vietnamDay(db.on(), 'next_review') }).count({ count: '*' }).groupBy('_id');
    },

    /** Số thẻ **chưa** đến hạn lúc [after] mà sẽ đến hạn trước hoặc đúng [until]. */
    countDueBetween({ userId, itemType, after, until }) {
      return countWhere([ownCards({ userId, itemType })], ['next_review', '>', after], ['next_review', '<=', until]);
    },

    /** Số thẻ theo từng hộp, dạng `[{ _id: box, count }]`. */
    countByBox({ userId, itemType }) {
      return cards().where(ownCards({ userId, itemType })).select({ _id: 'box' }).count({ count: '*' }).groupBy('box');
    },

    /** Số thẻ một loại của user, đến hạn hay chưa. */
    countCards({ userId, itemType }) {
      return countWhere([ownCards({ userId, itemType })]);
    },

    /**
     * Còn ai đang ôn nội dung này không — mọi user. Dùng để chặn xoá nội dung khi nó vẫn
     * nằm trong lịch ôn của người học.
     */
    async hasCardsForItem({ itemType, itemId }) {
      return Boolean(await cards().where(srsCards.matching({ [itemField(itemType)]: itemId })).first('id'));
    },

    /**
     * Ghi lịch mới **chỉ khi** thẻ vẫn đúng như lúc đọc. Trả `null` khi thua.
     *
     * So cả `box`, `streak` và `next_review` chứ không chỉ `_id`: đó là cách hai lượt trả
     * lời đồng thời, hay một lượt trả lời chạy đua với reset, không thể cùng thắng. `dueBy`
     * thêm điều kiện "vẫn đến hạn" cho lượt ôn; reset không truyền vì reset được phép khi
     * chưa đến hạn. Thẻ vừa bị xoá thì không được tạo lại ở đây (spec §3.5).
     */
    async compareAndSet({ progress, expectedNextReview, dueBy, next, session }) {
      const query = cards(session).where(srsCards.matching({
        _id: progress._id,
        user: progress.user,
        box: progress.box,
        streak: progress.streak,
        next_review: expectedNextReview,
      }));
      if (dueBy) query.where('next_review', '<=', dueBy);
      const { box, streak, next_review } = next;
      const won = await query.update(srsCards.changes({ box, streak, next_review }));
      return won ? readCard(await cards(session).where({ id: progress._id }).first()) : null;
    },

    deleteProgress(card) {
      return cards().where(ownCard(card)).delete();
    },

    /**
     * Nội dung của nhiều thẻ cùng loại trong **một** lượt đọc. Câu hỏi của bài tập đang ẩn
     * không được trả ra: người học không được thấy nó nữa, thẻ ra dạng mất nội dung.
     */
    async findContentByIds({ itemType, ids }) {
      if (ids.length === 0) return [];
      if (itemField(itemType) === 'question') return questions.findActiveByIds(ids);
      const [table, fields] = itemType === 'Vocabulary' ? [vocabularies, VOCABULARY_FIELDS] : [kanjis, KANJI_FIELDS];
      return (await db.on()(table.name).select(table.columns(fields)).whereIn('id', ids)).map(table.fromRow);
    },

    async contentExists({ itemType, itemId, session }) {
      if (itemField(itemType) === 'question') {
        return Boolean(await db.on(session)(exerciseQuestions.name)
          .join(exercises.name, exercises.column('_id'), exerciseQuestions.column('exercise'))
          .where(exerciseQuestions.matching({ _id: itemId }))
          .where(exercises.matching({ is_active: true }))
          .first(exerciseQuestions.column('_id')));
      }
      const table = itemType === 'Vocabulary' ? vocabularies : kanjis;
      return Boolean(await db.on(session)(table.name).where({ id: itemId }).first('id'));
    },
  };
};

export const srsRepository = createSrsRepository();

export default srsRepository;
