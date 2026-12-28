import { isDuplicateKeyError } from '../../shared/db/duplicate-key.js';
import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';
import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { withoutUndefined } from '../../shared/utils/object.js';
import { lessonContentRepository } from '../lessons/lesson-content.repository.js';
import { grammarRepository } from './grammar.repository.js';

/**
 * Body của form quản trị dùng `lessonID` và `relatedGrammar`; repository dùng
 * `lesson_id` và `related_grammar`. Trường không gửi bị bỏ hẳn để
 * không ghi đè nội dung cũ.
 */
const toDocument = ({ lessonID, relatedGrammar, ...fields }) =>
  withoutUndefined({ ...fields, lesson_id: lessonID, related_grammar: relatedGrammar });

const NOT_FOUND = 'Ngữ pháp không tồn tại.';

/**
 * Khoá tự nhiên `(level, title)` là unique, và xoá chỉ là xoá mềm — nên bản đã
 * xoá vẫn giữ khoá. Trùng khoá là lỗi của người nhập (409), không phải lỗi máy chủ.
 */
const rethrowDuplicate = (error, message) => {
  if (isDuplicateKeyError(error)) throw ApiError.conflict(message, { code: 'DUPLICATE_GRAMMAR' });
  throw error;
};

const CONTENT_KIND = 'grammar';

export const createGrammarService = ({
  repository,
  unitOfWork = defaultUnitOfWork,
  lessonContent = lessonContentRepository,
}) => ({
  /** Mặc định theo thứ tự giáo trình, để người học biết nên học mẫu nào trước. */
  async list({ page, limit, level, search, sortBy = 'course' }) {
    const filter = { is_active: true, level, search };
    const [items, total] = await Promise.all([
      repository.findPage({ filter, sortBy, skip: toSkip({ page, limit }), limit }),
      repository.count(filter),
    ]);
    return { items, total, page, limit };
  },

  async getDetail(id) {
    const grammar = await repository.findActive(id);
    if (!grammar) throw ApiError.notFound(NOT_FOUND);
    return grammar;
  },

  /**
   * Thêm mới; đúng khoá tự nhiên đang có một bản **đã xoá mềm** thì khôi phục bản
   * đó với nội dung mới. Không có nhánh này thì admin xoá một ngữ pháp rồi thêm
   * lại đúng tên đó sẽ bị chặn mãi, vì màn quản trị không hiện bản đã xoá. Khôi
   * phục giữ nguyên `_id`, nên tiến độ học đang trỏ vào ngữ pháp này nối lại đúng chỗ.
   */
  async create(input) {
    const document = toDocument(input);
    try {
      return await unitOfWork.run(async ({ session }) => {
        const revived = await repository.reviveInactive(
          { level: document.level, title: document.title, set: document },
          { session },
        );
        const grammar = revived ?? (await repository.create(document, { session }));
        await lessonContent.move({ kind: CONTENT_KIND, id: grammar._id, to: document.lesson_id, session });
        return { grammar, revived: Boolean(revived) };
      });
    } catch (error) {
      return rethrowDuplicate(error, `Cấp ${document.level} đã có ngữ pháp "${document.title}". Hãy đặt tiêu đề khác.`);
    }
  },

  async update(id, changes) {
    const set = toDocument(changes);
    const currentLesson = await repository.findLessonId(id);
    if (currentLesson === undefined) throw ApiError.notFound(NOT_FOUND);
    try {
      return await unitOfWork.run(async ({ session }) => {
        const grammar = await repository.updateById({ id, set }, { session });
        if (!grammar) throw ApiError.notFound(NOT_FOUND);
        if (set.lesson_id !== undefined) {
          await lessonContent.move({ kind: CONTENT_KIND, id, from: currentLesson, to: set.lesson_id, session });
        }
        return grammar;
      });
    } catch (error) {
      return rethrowDuplicate(error, 'Cấp độ này đã có ngữ pháp khác cùng tiêu đề (kể cả bản đã xoá). Hãy đặt tiêu đề khác.');
    }
  },

  async remove(id) {
    const grammar = await repository.deactivate(id);
    if (!grammar) throw ApiError.notFound(NOT_FOUND);
  },
});

export const grammarService = createGrammarService({ repository: grammarRepository });
