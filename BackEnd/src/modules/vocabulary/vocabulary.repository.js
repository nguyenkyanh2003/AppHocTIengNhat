import { database } from '../../shared/db/database.js';
import { easiestFirst, likePattern } from '../../shared/db/define-table.js';
import { kanjis, lessons, vocabularies } from '../../shared/db/tables.js';

const SEARCHED_FIELDS = ['word', 'hiragana', 'meaning'];
const RELATED_FIELDS = ['word', 'hiragana', 'meaning', 'level'];
/** Tên riêng trong giáo trình (桜大学, ...) không đáng gợi ý để học. */
const PROPER_NOUN = 'proper';

const ID = vocabularies.column('_id');
const LEVEL = vocabularies.column('level');

/**
 * Bảng `vocabularies` không có `created_at`, nhưng `id` bắt đầu bằng giờ tạo nên sắp giảm
 * dần theo `id` chính là "mới nhất trước".
 *
 * Kiểu nào cũng kết thúc bằng `id`: hàng nghìn từ cùng cấp và nhiều từ cùng mặt chữ, mà
 * MySQL không giữ thứ tự giữa các dòng bằng nhau, nên thiếu nó thì lật trang lặp từ này
 * và sót từ khác.
 */
const SORTS = Object.freeze({
  alphabet: (query) => query.orderBy([vocabularies.column('word'), ID]),
  difficulty: (query) => query.orderByRaw(...easiestFirst(vocabularies)).orderBy(ID),
  newest: (query) => query.orderBy(ID, 'desc'),
});

/** Kèm `lesson: { _id, title, level }` khi từ thuộc một bài. */
const withLesson = (db) => db(vocabularies.name)
  .leftJoin(lessons.name, lessons.column('_id'), vocabularies.column('lesson'))
  .select([...vocabularies.columns(), ...lessons.refColumns('lesson', ['title', 'level'])]);

const read = (row) => {
  if (!row) return null;
  const lesson = lessons.refFrom(row, 'lesson');
  return { ...vocabularies.fromRow(row), ...(lesson && { lesson }) };
};

/** Mọi truy vấn MySQL của từ vựng. */
export const createVocabularyRepository = ({ db = database } = {}) => {
  const findPopulatedById = async (id, { session } = {}) => read(await withLesson(db.on(session)).where(ID, id).first());

  const findByIdsInOrder = async (ids, { session } = {}) => {
    const rows = await db.on(session)(vocabularies.name).whereIn('id', ids);
    const byId = new Map(rows.map((row) => [row.id, vocabularies.fromRow(row)]));
    return ids.map((id) => byId.get(String(id))).filter(Boolean);
  };

  return {
    findPopulatedById,

    /** Trả về theo đúng thứ tự `ids`, tức thứ tự học trong bộ. */
    findByIdsInOrder,

    async findPage({ filter, sortBy, skip, limit }) {
      const query = withLesson(db.on()).where(vocabularies.matching(filter, SEARCHED_FIELDS)).offset(skip).limit(limit);
      return (await SORTS[sortBy](query)).map(read);
    },

    async count(filter) {
      const [{ total }] = await db.on()(vocabularies.name).where(vocabularies.matching(filter, SEARCHED_FIELDS)).count({ total: '*' });
      return total;
    },

    async findAll({ filter, sortBy }) {
      return (await SORTS[sortBy](withLesson(db.on()).where(vocabularies.matching(filter, SEARCHED_FIELDS)))).map(read);
    },

    async findById(id) {
      return vocabularies.fromRow(await db.on()(vocabularies.name).where({ id }).first());
    },

    async findKanjiByCharacters(characters) {
      if (characters.length === 0) return [];
      const rows = await db.on()(kanjis.name).whereIn('character', characters).select(kanjis.columns(['character', 'hanviet', 'meaning']));
      return rows.map(kanjis.fromRow);
    },

    /**
     * Từ liên quan để gợi ý học tiếp: từ chứa chung chữ Hán nếu có, không thì cùng chủ đề
     * và cùng cấp. Cùng cấp xếp trước để không gợi ý từ N1 cho người đang học N5.
     */
    async findRelated({ vocabulary, characters, limit }) {
      if (characters.length === 0 && !vocabulary.topic) return [];
      const level = vocabulary.level ?? null;
      const rows = await db.on()(vocabularies.name)
        .select(vocabularies.columns(RELATED_FIELDS))
        .whereNot(ID, vocabulary._id)
        .where((query) => {
          if (characters.length === 0) {
            query.where(vocabularies.matching({ topic: vocabulary.topic, level }));
            return;
          }
          // `<=>` so được cả NULL: từ chưa gán chủ đề vẫn được gợi ý.
          query.whereRaw('NOT (?? <=> ?)', [vocabularies.column('topic'), PROPER_NOUN]);
          query.where((any) => characters.forEach((character) => any.orWhere(vocabularies.column('word'), 'like', likePattern(character))));
        })
        .orderByRaw('(?? <=> ?) DESC, ??', [LEVEL, level, ID])
        .limit(limit);
      return rows.map(vocabularies.fromRow);
    },

    /** Chỉ các trường dùng để chia bộ, theo thứ tự nhập từ giáo trình. */
    async findSetFields(level) {
      const rows = await db.on()(vocabularies.name)
        .where({ level })
        .select(vocabularies.columns(['topic', 'word_type', 'difficulty']))
        .orderBy(ID);
      return rows.map(vocabularies.fromRow);
    },

    async create(payload, { session } = {}) {
      const row = vocabularies.newRow(payload);
      await db.on(session)(vocabularies.name).insert(row);
      return findPopulatedById(row.id, { session });
    },

    /** `null` khi không có từ này. */
    async updateById(id, set, { session } = {}) {
      const row = vocabularies.changes(set);
      if (Object.keys(row).length > 0) await db.on(session)(vocabularies.name).where({ id }).update(row);
      return findPopulatedById(id, { session });
    },

    async deleteById(id, { session } = {}) {
      return (await db.on(session)(vocabularies.name).where({ id }).delete()) > 0;
    },

    async insertMany(docs, { session } = {}) {
      const rows = docs.map((doc) => vocabularies.newRow(doc));
      await db.on(session)(vocabularies.name).insert(rows);
      return findByIdsInOrder(rows.map((row) => row.id), { session });
    },

    /** Các cặp (word, hiragana) trong [pairs] đã có trong kho. */
    async findExistingWords(pairs) {
      if (pairs.length === 0) return [];
      return db.on()(vocabularies.name)
        .whereIn(['word', 'hiragana'], pairs.map(({ word, hiragana }) => [word, hiragana]))
        .select('word', 'hiragana');
    },

    async lessonExists(id) {
      return Boolean(await db.on()(lessons.name).where({ id }).first('id'));
    },
  };
};

export const vocabularyRepository = createVocabularyRepository();

export default vocabularyRepository;
