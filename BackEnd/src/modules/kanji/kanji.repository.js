import { database } from '../../shared/db/database.js';
import { kanjis, LESSON_LINKS, lessons } from '../../shared/db/tables.js';

const SEARCHED_FIELDS = ['character', 'hanviet', 'onyomi', 'kunyomi', 'meaning', 'meaning_en'];

/** Thứ tự nhập kho (cũng là thứ tự giáo trình); `id` đi kèm để trang không lặp hay sót chữ. */
const OLDEST_FIRST = ['created_at', 'id'];

/** Mọi truy vấn MySQL của Kanji. */
export const createKanjiRepository = ({ db = database } = {}) => {
  const find = (filter) => db.on()(kanjis.name).where(kanjis.matching(filter, SEARCHED_FIELDS));
  const findById = async (id, { session } = {}) => kanjis.fromRow(await db.on(session)(kanjis.name).where({ id }).first());

  return {
    findById,

    async findPage({ filter, skip, limit }) {
      return (await find(filter).orderBy(OLDEST_FIRST).offset(skip).limit(limit)).map(kanjis.fromRow);
    },

    async count(filter) {
      const [{ total }] = await find(filter).count({ total: '*' });
      return total;
    },

    /** Số chữ của từng bộ thủ trong [filter]: `[{ radical, count }]`, bỏ chữ chưa có bộ. */
    countByRadical(filter) {
      return find(filter).whereNotNull('radical').select('radical').count({ count: '*' }).groupBy('radical');
    },

    async search({ filter, limit }) {
      return (await find(filter).orderBy(OLDEST_FIRST).limit(limit)).map(kanjis.fromRow);
    },

    /** Chữ trong [characters] đã có trong kho. */
    findCharacters(characters) {
      return db.on()(kanjis.name).whereIn('character', characters).pluck('character');
    },

    /** ID trong [ids] ứng với bài học có thật. */
    existingLessonIds(ids) {
      return db.on()(lessons.name).whereIn('id', ids).pluck('id');
    },

    async create(doc, { session } = {}) {
      const row = kanjis.newRow(doc);
      await db.on(session)(kanjis.name).insert(row);
      return findById(row.id, { session });
    },

    async insertMany(docs, { session } = {}) {
      const rows = docs.map((doc) => kanjis.newRow(doc));
      await db.on(session)(kanjis.name).insert(rows);
      return rows.map((row, index) => ({ ...docs[index], _id: row.id }));
    },

    /** `null` khi không có chữ này. */
    async updateById({ id, set }, { session } = {}) {
      await db.on(session)(kanjis.name).where({ id }).update(kanjis.changes(set));
      return findById(id, { session });
    },

    /** Bài học đang liệt kê chữ này trong bảng nối. */
    async findLessonsUsing(id) {
      const { table, column } = LESSON_LINKS.kanji;
      const rows = await db.on()(table).join(lessons.name, lessons.column('_id'), `${table}.lesson_id`)
        .where(`${table}.${column}`, id).select(lessons.columns(['title'])).orderBy(lessons.column('_id'));
      return rows.map(lessons.fromRow);
    },

    async deleteById(id) {
      return (await db.on()(kanjis.name).where({ id }).delete()) > 0;
    },
  };
};

export const kanjiRepository = createKanjiRepository();

export default kanjiRepository;
