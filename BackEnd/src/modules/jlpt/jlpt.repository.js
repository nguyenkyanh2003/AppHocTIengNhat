import { database } from '../../shared/db/database.js';
import { jlptExams, jlptResults } from '../../shared/db/tables.js';
import { jlptSectionRepository } from './jlpt-section.repository.js';

/** Người học chỉ thấy đề đã xuất bản và còn hoạt động. */
const PUBLISHED = Object.freeze({ is_published: true, is_active: true });

/**
 * N5 trước, N1 sau (đúng thứ tự khai báo ENUM), trong một cấp đề mới trước.
 * Người học tìm đề theo cấp mình đang ôn, không theo ngày soạn đề.
 */
const EXAM_ORDER = [
  { column: 'level', order: 'asc' },
  ...['exam_year', 'exam_month', 'created_at', 'id'].map((column) => ({ column, order: 'desc' })),
];

/** Truy vấn MySQL để xem đề, đáp án và luyện nhanh. Phần nộp đề ở `jlpt-submission.repository.js`. */
export const createJlptRepository = ({ db = database, sections = jlptSectionRepository } = {}) => {
  const published = (filter) => db.on()(jlptExams.name).where(jlptExams.matching({ ...filter, ...PUBLISHED }));

  const withSections = async (rows, options) => {
    const contents = await sections.findByExams(rows.map((row) => row.id), options);
    return rows.map((row) => ({ ...jlptExams.fromRow(row), sections: contents.get(row.id) }));
  };

  return {
    async findPublishedPage({ filter, skip, limit }) {
      return withSections(await published(filter).orderBy(EXAM_ORDER).offset(skip).limit(limit));
    },

    async countPublished(filter) {
      const [{ total }] = await published(filter).count({ total: '*' });
      return total;
    },

    /** Kết quả gần nhất của người học trên từng đề (mỗi cặp người–đề một dòng). */
    async findLatestResults({ userId, examIds }) {
      const rows = await db.on()(jlptResults.name)
        .where(jlptResults.matching({ user: userId, exam: examIds }))
        .select(jlptResults.columns(['exam', 'score', 'max_score', 'is_passed', 'taken_at', 'createdAt']));
      return rows.map(jlptResults.fromRow);
    },

    async findPublished(id) {
      const [exam] = await withSections(await published({ _id: id }));
      return exam ?? null;
    },

    async hasResult({ userId, examId }) {
      return Boolean(await db.on()(jlptResults.name).where({ user_id: userId, exam_id: examId }).first('id'));
    },

    /** Chỉ lấy một phần thi của mọi đề phù hợp: đủ để rút câu luyện nhanh. */
    async findPracticeSections({ type, level }) {
      return withSections(await published({ level }).select(jlptExams.columns(['level', 'title'])), { sections: [type] });
    },
  };
};

export const jlptRepository = createJlptRepository();
