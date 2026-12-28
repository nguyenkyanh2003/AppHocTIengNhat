import { database } from '../../shared/db/database.js';
import { easiestFirst } from '../../shared/db/define-table.js';
import { grammars, lessons } from '../../shared/db/tables.js';

const SEARCHED_FIELDS = ['title', 'structure', 'meaning'];
const RELATED_FIELDS = ['title', 'structure', 'level'];
const RELATIONS = 'grammar_relations';
const ID = grammars.column('_id');

/**
 * `course` là thứ tự giáo trình: cấp dễ trước, rồi theo bài đầu tiên dạy mẫu đó (cấp và số
 * thứ tự của bài trong `lesson_id`). Mẫu chưa gắn bài nào xếp cuối cấp của nó. Kiểu nào
 * cũng kết thúc bằng `id` để thứ tự cố định giữa các trang.
 */
const SORTS = Object.freeze({
  course: (query) => query
    .orderByRaw(...easiestFirst(grammars))
    .orderByRaw(...easiestFirst(lessons))
    .orderBy([lessons.column('order'), ID]),
  title: (query) => query.orderBy([grammars.column('title'), ID]),
  newest: (query) => query.orderBy([{ column: grammars.column('createdAt'), order: 'desc' }, { column: ID, order: 'desc' }]),
});

/** `lesson_id` là `{ _id, title, level }`, hoặc `null` khi chưa gắn bài. */
const withLesson = (db) => db(grammars.name)
  .leftJoin(lessons.name, lessons.column('_id'), grammars.column('lesson_id'))
  .select([...grammars.columns(), ...lessons.refColumns('lesson', ['title', 'level'])]);

const read = (row) => row && { ...grammars.fromRow(row), lesson_id: lessons.refFrom(row, 'lesson') };

/** Mọi truy vấn MySQL của ngữ pháp. */
export const createGrammarRepository = ({ db = database } = {}) => {
  const relatedIds = (id, session) => db.on(session)(RELATIONS).where({ grammar_id: id }).orderBy('related_id').pluck('related_id');

  const findPlain = async (id, session) => {
    const row = await db.on(session)(grammars.name).where({ id }).first();
    return row ? { ...grammars.fromRow(row), related_grammar: await relatedIds(id, session) } : null;
  };

  /** Ghi lại danh sách ngữ pháp liên quan; không gửi thì giữ nguyên. */
  const saveRelated = async (id, related, session) => {
    if (!related) return;
    await db.on(session)(RELATIONS).where({ grammar_id: id }).delete();
    const ids = await db.on(session)(grammars.name).whereIn('id', related).pluck('id');
    if (ids.length > 0) await db.on(session)(RELATIONS).insert(ids.map((relatedId) => ({ grammar_id: id, related_id: relatedId })));
  };

  const update = async (id, { related_grammar: related, ...set }, session) => {
    await db.on(session)(grammars.name).where({ id }).update(grammars.changes(set));
    const updated = await findPlain(id, session);
    if (!updated || !related) return updated;
    await saveRelated(id, related, session);
    return findPlain(id, session);
  };

  return {
    async findPage({ filter, sortBy, skip, limit }) {
      const query = withLesson(db.on()).where(grammars.matching(filter, SEARCHED_FIELDS)).offset(skip).limit(limit);
      return (await SORTS[sortBy](query)).map(read);
    },

    async count(filter) {
      const [{ total }] = await db.on()(grammars.name).where(grammars.matching(filter, SEARCHED_FIELDS)).count({ total: '*' });
      return total;
    },

    /**
     * Chi tiết một ngữ pháp đang hoạt động. Không đếm lượt xem: mỗi lần mở lại đều cộng
     * thì con số chẳng nói lên điều gì, và app không còn sắp theo nó.
     */
    async findActive(id) {
      const grammar = read(await withLesson(db.on()).where(grammars.matching({ _id: id, is_active: true })).first());
      if (!grammar) return null;
      const related = await db.on()(RELATIONS)
        .join(grammars.name, ID, `${RELATIONS}.related_id`)
        .where(`${RELATIONS}.grammar_id`, id)
        .select(grammars.columns(RELATED_FIELDS))
        .orderBy(ID);
      return { ...grammar, related_grammar: related.map(grammars.fromRow) };
    },

    /** Bật lại bản đã xoá mềm có đúng khoá tự nhiên `(level, title)`, ghi nội dung mới. */
    async reviveInactive({ level, title, set }, { session } = {}) {
      const hidden = await db.on(session)(grammars.name).where({ level, title, is_active: false }).first('id');
      return hidden ? update(hidden.id, { ...set, is_active: true }, session) : null;
    },

    async create({ related_grammar: related, ...doc }, { session } = {}) {
      const row = grammars.newRow(doc);
      await db.on(session)(grammars.name).insert(row);
      await saveRelated(row.id, related, session);
      return findPlain(row.id, session);
    },

    /** ID bài đang gắn, để biết chuyển bài từ đâu; `undefined` khi không có ngữ pháp này. */
    async findLessonId(id) {
      return (await db.on()(grammars.name).where({ id }).first('lesson_id'))?.lesson_id;
    },

    /** `null` khi không có ngữ pháp này. */
    updateById({ id, set }, { session } = {}) {
      return update(id, set, session);
    },

    deactivate(id) {
      return update(id, { is_active: false });
    },
  };
};

export const grammarRepository = createGrammarRepository();
