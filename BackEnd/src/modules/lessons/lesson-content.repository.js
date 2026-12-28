import { database } from '../../shared/db/database.js';
import { LESSON_LINKS } from '../../shared/db/tables.js';

const sameId = (a, b) => String(a ?? '') === String(b ?? '');

/**
 * Giữ bảng nối bài học – nội dung khớp với khoá ngoại `lesson_id` của từ vựng, ngữ pháp, Kanji.
 *
 * Màn học và tiến độ bài đọc bảng nối trước, khoá ngoại chỉ là dự phòng cho bài chưa có
 * dòng nối nào. Ghi mỗi khoá ngoại thì từ quản trị viên vừa thêm vào bài không hiện ra
 * trong bài, và mục đã gỡ vẫn tính vào tổng nên bài không bao giờ học đủ.
 *
 * Chạy trong cùng transaction với lệnh ghi nội dung (`session`).
 */
export const createLessonContentRepository = ({ db = database } = {}) => {
  /**
   * Bài chưa có dòng nối nào thì bỏ qua: nó đang đọc theo khoá ngoại, thêm một dòng sẽ
   * che mất mọi nội dung còn lại.
   */
  const attach = async ({ kind, ids, lessonId, session }) => {
    const { table, column } = LESSON_LINKS[kind];
    const query = db.on(session);
    const linked = await query(table).where({ lesson_id: lessonId }).forUpdate().select(column, 'position');
    if (linked.length === 0) return;

    const existing = new Set(linked.map((row) => row[column]));
    const next = Math.max(...linked.map((row) => row.position)) + 1;
    const added = [...new Set(ids.map(String))].filter((id) => !existing.has(id));
    if (added.length === 0) return;
    await query(table).insert(added.map((id, index) => ({ lesson_id: lessonId, [column]: id, position: next + index })));
  };

  /** Không truyền `lessonId` là gỡ khỏi mọi bài. */
  const detach = async ({ kind, id, lessonId, session }) => {
    const { table, column } = LESSON_LINKS[kind];
    await db.on(session)(table).where({ [column]: id, ...(lessonId && { lesson_id: lessonId }) }).delete();
  };

  return {
    attach,
    detach,

    /**
     * Chuyển một mục từ bài `from` sang bài `to`; một trong hai để trống được.
     * Chỉ gỡ khỏi `from`: một ngữ pháp có thể nằm trong nhiều bài.
     */
    async move({ kind, id, from, to, session }) {
      if (from && !sameId(from, to)) await detach({ kind, id, lessonId: from, session });
      if (to) await attach({ kind, ids: [id], lessonId: to, session });
    },
  };
};

export const lessonContentRepository = createLessonContentRepository();
