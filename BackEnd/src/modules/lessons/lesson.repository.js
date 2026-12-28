import { database } from '../../shared/db/database.js';
import { exercises, grammars, kanjis, LESSON_LINKS, lessons, lessonVideos, vocabularies } from '../../shared/db/tables.js';
import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';

const SEARCHED_FIELDS = ['title', 'description'];

/**
 * Danh sách chỉ cần đủ để dựng thẻ bài học. Lời thoại theo từng giây của video và nội
 * dung HTML là phần nặng nhất của một bài và chỉ màn chi tiết dùng: gửi kèm danh sách thì
 * mỗi lần mở trang Bài học phải tải và giải mã vô ích.
 */
const HEAVY_FIELDS = ['content_html'];
const HEAVY_VIDEO_FIELDS = ['transcript', 'vocabulary'];

/** Trường của bài học giữ từng loại nội dung, và bảng chứa nội dung đó. */
const CONTENT = Object.freeze({
  vocabularies: { ...LESSON_LINKS.vocabulary, items: vocabularies },
  grammars: { ...LESSON_LINKS.grammar, items: grammars },
  kanjis: { ...LESSON_LINKS.kanji, items: kanjis },
});

const groupBy = (rows, key, read) => {
  const groups = new Map();
  for (const row of rows) {
    if (!groups.has(row[key])) groups.set(row[key], []);
    groups.get(row[key]).push(read(row));
  }
  return groups;
};

const without = (table, names) => table.columns().filter((column) => !names.some((name) => table.column(name) === column));

const readVideo = (row) => {
  const { _id, lesson, position, ...video } = lessonVideos.fromRow(row);
  return video;
};

/**
 * Mọi truy vấn MySQL của bài học, kể cả nội dung thuộc bài.
 *
 * Từ vựng, ngữ pháp và Kanji có hai cách gắn với bài: bảng nối (một mục nằm ở nhiều bài
 * được, có thứ tự) và khoá ngoại `lesson_id` trên chính mục đó (bài gốc).
 */
export const createLessonRepository = ({ db = database, unitOfWork = defaultUnitOfWork } = {}) => {
  const matching = ({ type, ...filter }) => (query) => {
    query.where(lessons.matching(filter, SEARCHED_FIELDS));
    if (type) query.where(lessons.containing(['type'], type));
  };

  const videosOf = async (lessonIds, columns) =>
    groupBy(await db.on()(lessonVideos.name).whereIn('lesson_id', lessonIds).select(columns).orderBy('position'), 'lesson_id', readVideo);

  /** Bài học kèm video và **mã** nội dung theo thứ tự trong bài. */
  const withLinks = async (rows, videoColumns) => {
    const ids = rows.map((row) => row.id);
    const kinds = Object.entries(CONTENT);
    const [videos, ...links] = await Promise.all([
      videosOf(ids, videoColumns),
      ...kinds.map(async ([, { table, column }]) =>
        groupBy(await db.on()(table).whereIn('lesson_id', ids).orderBy('position'), 'lesson_id', (row) => row[column])),
    ]);
    return rows.map((row) => ({
      ...lessons.fromRow(row),
      videos: videos.get(row.id) ?? [],
      ...Object.fromEntries(kinds.map(([field], index) => [field, links[index].get(row.id) ?? []])),
    }));
  };

  /** Bài vừa ghi, `null` khi không có bài này. */
  const findSaved = async (id) => (await withLinks(await db.on()(lessons.name).where({ id }), lessonVideos.columns()))[0] ?? null;

  /** Nội dung gắn qua bảng nối, theo thứ tự trong bài. Ngữ pháp đã xoá mềm vẫn còn dòng nối nên phải lọc. */
  const linkedContent = async ({ table, column, items }, lessonId) => {
    const query = db.on()(table)
      .join(items.name, items.column('_id'), `${table}.${column}`)
      .where(`${table}.lesson_id`, lessonId)
      .select(items.columns())
      .orderBy(`${table}.position`);
    if (items === grammars) query.where(grammars.column('is_active'), true);
    return (await query).map(items.fromRow);
  };

  const ownContent = (table, filter) =>
    db.on()(table.name).where(table.matching(filter)).orderBy('id').then((rows) => rows.map(table.fromRow));

  return {
    /** Cấp dễ trước, trong cấp theo thứ tự bài. */
    async findMany({ filter, skip, limit }) {
      const rows = await db.on()(lessons.name)
        .where(matching(filter))
        .select(without(lessons, HEAVY_FIELDS))
        .orderBy(['level', 'position', 'id'])
        .offset(skip)
        .limit(limit);
      return withLinks(rows, without(lessonVideos, HEAVY_VIDEO_FIELDS));
    },

    async count(filter) {
      const [{ total }] = await db.on()(lessons.name).where(matching(filter)).count({ total: '*' });
      return total;
    },

    async findById(id) {
      const lesson = lessons.fromRow(await db.on()(lessons.name).where({ id }).first());
      if (!lesson) return null;
      const kinds = Object.entries(CONTENT);
      const [videos, ...contents] = await Promise.all([
        videosOf([id], lessonVideos.columns()),
        ...kinds.map(([, link]) => linkedContent(link, id)),
      ]);
      return {
        ...lesson,
        videos: videos.get(id) ?? [],
        ...Object.fromEntries(kinds.map(([field], index) => [field, contents[index]])),
      };
    },

    findVocabulariesByLesson: (lessonId) => ownContent(vocabularies, { lesson: lessonId }),
    findActiveGrammarsByLesson: (lessonId) => ownContent(grammars, { lesson_id: lessonId, is_active: true }),
    findKanjisByLesson: (lessonId) => ownContent(kanjis, { lessonId }),

    /** Tình huống đang thực sự có bài học; có `level` thì chỉ lấy chủ đề có bài ở đúng cấp đó. */
    distinctSituations({ level } = {}) {
      return db.on()(lessons.name).whereNotNull('situation').where(lessons.matching({ level })).distinct().pluck('situation');
    },

    async aggregateStats() {
      const grouped = (field) => db.on()(lessons.name).select({ _id: field }).count({ count: '*' }).groupBy(field);
      const [[{ totalLessons }], byLevel, byType] = await Promise.all([
        db.on()(lessons.name).count({ totalLessons: '*' }),
        // ENUM khai báo N5 → N1 nên sắp giảm dần ra N1 → N5.
        grouped('level').orderBy('level', 'desc'),
        grouped('type').whereNotNull('type').whereNot('type', '').orderBy([{ column: 'count', order: 'desc' }, 'type']),
      ]);
      return { totalLessons, byLevel, byType };
    },

    async create(input) {
      const row = lessons.newRow(input);
      await db.on()(lessons.name).insert(row);
      return findSaved(row.id);
    },

    /** `null` khi không có bài này. */
    async updateById(id, input) {
      await db.on()(lessons.name).where({ id }).update(lessons.changes(input));
      return findSaved(id);
    },

    /**
     * Ngữ pháp đã ẩn vẫn giữ `lesson_id`, và khoá ngoại không cho xoá bài khi còn mục trỏ tới:
     * gỡ chúng khỏi bài trước. Còn mục đang dùng thì khoá ngoại vẫn chặn và cả hai lệnh cùng huỷ.
     */
    deleteById(id) {
      return unitOfWork.run(async ({ session }) => {
        await session(grammars.name).where(grammars.matching({ lesson_id: id, is_active: false })).update(grammars.changes({ lesson_id: null }));
        return (await session(lessons.name).where({ id }).delete()) > 0;
      });
    },

    /** Ngữ pháp đã xoá mềm không tính: quản trị viên không thấy nó để gỡ khỏi bài. */
    async countRelated(lessonIds) {
      const countOf = async (table, filter = {}) => {
        const [{ total }] = await db.on()(table.name).whereIn('lesson_id', lessonIds).where(table.matching(filter)).count({ total: '*' });
        return total;
      };
      const [vocabulary, kanji, grammar, exercise] = await Promise.all([
        countOf(vocabularies),
        countOf(kanjis),
        countOf(grammars, { is_active: true }),
        countOf(exercises),
      ]);
      return { vocabulary, kanji, grammar, exercise };
    },
  };
};

export const lessonRepository = createLessonRepository();

export default lessonRepository;
