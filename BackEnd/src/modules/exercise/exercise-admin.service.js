import { isDuplicateKeyError } from '../../shared/db/duplicate-key.js';
import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { withoutUndefined } from '../../shared/utils/object.js';
import { escapeRegExp } from '../../shared/utils/regexp.js';
import { exerciseAdminRepository } from './exercise-admin.repository.js';

const notFound = () => ApiError.notFound('Không tìm thấy bài tập.');

const toListItem = ({ questions, ...exercise }) => ({ ...exercise, question_count: questions?.length ?? 0 });

/** Khoá tự nhiên `(lesson_id, title)` là unique: trùng là lỗi của người nhập, không phải của máy chủ. */
const rethrowDuplicate = (error) => {
  if (isDuplicateKeyError(error)) {
    throw ApiError.conflict('Bài học này đã có bài tập cùng tên. Hãy đặt tên khác.', { code: 'DUPLICATE_EXERCISE' });
  }
  throw error;
};

/** Soạn bài tập. Phần người học làm bài nằm ở `exercise.service.js`. */
export const createExerciseAdminService = ({ repository = exerciseAdminRepository } = {}) => {
  const requireLesson = async (id) => {
    if (id && !(await repository.lessonExists(id))) throw ApiError.notFound('Không tìm thấy bài học đã chọn.');
  };

  return {
    async list({ page, limit, level, type, lesson, status, search }) {
      const filter = withoutUndefined({
        level,
        type,
        lesson_id: lesson,
        is_active: status === undefined ? undefined : status === 'active',
        title: search && { $regex: escapeRegExp(search), $options: 'i' },
      });
      const [items, total] = await Promise.all([
        repository.findPage({ filter, skip: toSkip({ page, limit }), limit }),
        repository.count(filter),
      ]);
      return { items: items.map(toListItem), total, page, limit };
    },

    /** Đủ cả đáp án đúng và lời giải, để form sửa. */
    async detail(id) {
      const exercise = await repository.findById(id);
      if (!exercise) throw notFound();
      return exercise;
    },

    async create(input) {
      await requireLesson(input.lesson_id);
      return repository.create(input).catch(rethrowDuplicate);
    },

    async update(id, changes) {
      await requireLesson(changes.lesson_id);
      const exercise = await repository.updateById({ id, set: changes }).catch(rethrowDuplicate);
      if (!exercise) throw notFound();
      return exercise;
    },

    /** Bài đã có người nộp thì chỉ ẩn được: xoá đi là lịch sử làm bài của họ mất đề để xem lại. */
    async remove(id) {
      if (await repository.hasResults(id)) {
        throw ApiError.conflict('Đã có người nộp bài này nên không xoá được. Hãy ẩn bài để người học không thấy nữa.', {
          code: 'EXERCISE_HAS_RESULTS',
        });
      }
      if (!(await repository.deleteById(id))) throw notFound();
    },
  };
};

export const exerciseAdminService = createExerciseAdminService();
