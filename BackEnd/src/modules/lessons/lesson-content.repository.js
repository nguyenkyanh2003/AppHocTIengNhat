import Lesson from '../../../model/Lesson.js';

/** Mảng của `Lesson` giữ từng loại nội dung. */
const ARRAY_OF = Object.freeze({ vocabulary: 'vocabularies', grammar: 'grammars', kanji: 'kanjis' });

const sameId = (a, b) => String(a ?? '') === String(b ?? '');

/**
 * Giữ mảng nội dung của bài học khớp với khoá ngoại của từ vựng, ngữ pháp, Kanji.
 *
 * Màn học và tiến độ bài đọc mảng này trước, khoá ngoại chỉ là dự phòng cho bài
 * có mảng rỗng. Ghi mỗi khoá ngoại thì từ quản trị viên vừa thêm vào bài không
 * hiện ra trong bài, và ID đã xoá vẫn tính vào tổng nên bài không bao giờ học đủ.
 *
 * Chạy trong cùng transaction với lệnh ghi nội dung (`session`).
 */
export const createLessonContentRepository = ({ Lesson: lessonModel = Lesson } = {}) => {
  /**
   * Bài có mảng rỗng thì bỏ qua: nó đang đọc theo khoá ngoại, thêm một phần tử
   * vào mảng sẽ che mất mọi nội dung còn lại.
   */
  const attach = ({ kind, ids, lessonId, session }) => {
    const field = ARRAY_OF[kind];
    return lessonModel.updateOne(
      { _id: lessonId, [`${field}.0`]: { $exists: true } },
      { $addToSet: { [field]: { $each: ids } } },
      { session },
    );
  };

  /** Không truyền `lessonId` là gỡ khỏi mọi bài. */
  const detach = ({ kind, id, lessonId, session }) => {
    const field = ARRAY_OF[kind];
    return lessonModel.updateMany(
      { [field]: id, ...(lessonId && { _id: lessonId }) },
      { $pull: { [field]: id } },
      { session },
    );
  };

  return {
    attach,
    detach,

    /**
     * Chuyển một mục từ bài `from` sang bài `to`; một trong hai để trống được.
     * Chỉ gỡ khỏi `from`: một ngữ pháp có thể nằm trong mảng của nhiều bài.
     */
    async move({ kind, id, from, to, session }) {
      if (from && !sameId(from, to)) await detach({ kind, id, lessonId: from, session });
      if (to) await attach({ kind, ids: [id], lessonId: to, session });
    },
  };
};

export const lessonContentRepository = createLessonContentRepository();
