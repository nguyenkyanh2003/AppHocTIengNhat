import { isDuplicateKeyError } from '../../shared/db/duplicate-key.js';
import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';
import { readSheetRows } from '../../shared/excel/sheet.js';
import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { escapeRegExp } from '../../shared/utils/regexp.js';
import { lessonContentRepository } from '../lessons/lesson-content.repository.js';
import { toSrsProgressDto } from '../srs/srs.dto.js';
import { srsRepository } from '../srs/srs.repository.js';
import { initialProgress } from '../srs/srs-scheduling.js';
import { REQUIRED_HEADERS, toKanjiDocuments } from './kanji-import.js';
import { radicalInfo } from './kanji-radicals.js';
import { kanjiRepository } from './kanji.repository.js';

const ITEM_TYPE = 'Kanji';
const CONTENT_KIND = 'kanji';
const SEARCH_LIMIT = 50;
const SEARCHED_FIELDS = ['character', 'hanviet', 'onyomi', 'kunyomi', 'meaning', 'meaning_en'];

const kanjiNotFound = () => ApiError.notFound('Không tìm thấy Kanji.');

/** Kèm tên và nghĩa của bộ thủ, để app hiện "Bộ Thủy 水" mà không phải giữ bảng 214 bộ. */
const withRadical = (kanji) => (kanji.radical ? { ...kanji, radical_info: radicalInfo(kanji.radical) } : kanji);

/** Từ khoá khớp nguyên văn, không phân biệt hoa thường, ở bất kỳ trường nào trong `SEARCHED_FIELDS`. */
const matching = (keyword) => {
  const pattern = { $regex: escapeRegExp(keyword), $options: 'i' };
  return { $or: SEARCHED_FIELDS.map((field) => ({ [field]: pattern })) };
};

const duplicateKanji = (message) => ApiError.conflict(message, { code: 'DUPLICATE_KANJI' });

/** Unique index `character` là chỗ chặn cuối khi hai lần ghi chạy cùng lúc. */
const rethrowDuplicate = (error) => {
  if (isDuplicateKeyError(error)) throw duplicateKanji('Chữ Kanji này đã có trong kho.');
  throw error;
};

/**
 * Kho Kanji và lịch ôn của nó (spec Kanji SRS §2).
 *
 * Thêm vào ôn tập chỉ tạo thẻ: không cộng XP, không đụng tiến độ bài học —
 * XP đến từ các lượt ôn sau đó, như thẻ từ vựng. Thẻ đi qua `srsRepository`
 * để hình dạng dữ liệu SRS chỉ được biết ở một chỗ.
 */
export const createKanjiService = ({
  repository = kanjiRepository,
  srs = srsRepository,
  clock = () => new Date(),
  unitOfWork = defaultUnitOfWork,
  readSheet = readSheetRows,
  lessonContent = lessonContentRepository,
} = {}) => {
  const assertLessonsExist = async (ids) => {
    const existing = new Set(await repository.existingLessonIds(ids));
    const missing = ids.filter((id) => !existing.has(id));
    if (missing.length > 0) throw ApiError.notFound(`Không tìm thấy bài học ${missing.join(', ')}.`);
  };

  return {
    async list({ page, limit, level, radical, search }) {
      const filter = { ...(level && { level }), ...(radical && { radical }), ...(search && matching(search)) };
      const [items, total] = await Promise.all([
        repository.findPage({ filter, skip: toSkip({ page, limit }), limit }),
        repository.count(filter),
      ]);
      return { items: items.map(withRadical), total, page, limit };
    },

    /**
     * Các bộ thủ có chữ trong [level] (mọi cấp khi bỏ trống), bộ nhiều chữ trước:
     * học bộ "năng suất" trước thì nhận ra được nhiều chữ nhất. Danh sách rỗng
     * khi kho chưa có chữ nào mang số bộ.
     */
    async radicals({ level }) {
      const rows = await repository.countByRadical(level ? { level } : {});
      return rows
        .map(({ radical, count }) => ({ ...radicalInfo(radical), count }))
        .filter((row) => row.character)
        .sort((a, b) => b.count - a.count || a.number - b.number);
    },

    /** Không thấy là danh sách rỗng. */
    async search({ keyword, level }) {
      const filter = { ...(level && { level }), ...matching(keyword) };
      return (await repository.search({ filter, limit: SEARCH_LIMIT })).map(withRadical);
    },

    /** Chi tiết một chữ kèm tiến độ ôn của user đang xem, `null` khi chưa thêm. */
    async getDetail({ id, userId }) {
      const kanji = await repository.findById(id);
      if (!kanji) throw kanjiNotFound();

      const progress = await srs.findProgress({ userId, itemId: id, itemType: ITEM_TYPE });
      return { ...withRadical(kanji), srs_progress: progress ? toSrsProgressDto(progress) : null };
    },

    /** Tạo thẻ hộp 1, hoặc trả thẻ đã có mà **không** đổi lịch. Bấm hai lần vẫn một thẻ. */
    async markLearned({ id, userId }) {
      if (!(await repository.findById(id))) throw kanjiNotFound();

      const { progress, created } = await srs.ensureProgress({
        userId,
        itemId: id,
        itemType: ITEM_TYPE,
        initial: initialProgress(clock()),
      });
      return { progress: toSrsProgressDto(progress), created };
    },

    async unmarkLearned({ id, userId }) {
      const deleted = await srs.deleteProgress({ userId, itemId: id, itemType: ITEM_TYPE });
      if (deleted === 0) throw ApiError.notFound('Chữ Kanji này chưa có trong lịch ôn.');
    },

    async create(input) {
      if (input.lessonId) await assertLessonsExist([input.lessonId]);
      return unitOfWork
        .run(async ({ session }) => {
          const kanji = await repository.create(input, { session });
          await lessonContent.move({ kind: CONTENT_KIND, id: kanji._id, to: input.lessonId, session });
          return kanji;
        })
        .catch(rethrowDuplicate);
    },

    /** Đổi sang bài khác thì bài đó phải có thật; gỡ khỏi bài (`null`) thì không cần kiểm. */
    async update(id, changes) {
      const current = await repository.findById(id);
      if (!current) throw kanjiNotFound();
      if (changes.lessonId) await assertLessonsExist([changes.lessonId]);
      return unitOfWork
        .run(async ({ session }) => {
          const kanji = await repository.updateById({ id, set: changes }, { session });
          if (!kanji) throw kanjiNotFound();
          if (changes.lessonId !== undefined) {
            await lessonContent.move({ kind: CONTENT_KIND, id, from: current.lessonId, to: changes.lessonId, session });
          }
          return kanji;
        })
        .catch(rethrowDuplicate);
    },

    /** Nhập cả file hoặc không nhập gì: lỗi ở bất kỳ dòng nào cũng bỏ cả file. */
    async importSheet(buffer) {
      const { documents, errors } = toKanjiDocuments(await readSheet(buffer, { requiredHeaders: REQUIRED_HEADERS }));
      if (errors.length > 0) {
        throw ApiError.badRequest('Lỗi dữ liệu trong file Excel.', { code: 'INVALID_SHEET', details: errors });
      }
      if (documents.length === 0) throw ApiError.badRequest('File Excel không có dữ liệu.');

      await assertLessonsExist([...new Set(documents.map((doc) => doc.lessonId))]);
      const taken = await repository.findCharacters(documents.map((doc) => doc.character));
      if (taken.length > 0) throw duplicateKanji(`Kho đã có các chữ: ${taken.join(', ')}.`);

      const inserted = await unitOfWork
        .run(async ({ session }) => {
          const kanjis = await repository.insertMany(documents, { session });
          for (const kanji of kanjis) {
            await lessonContent.move({ kind: CONTENT_KIND, id: kanji._id, to: kanji.lessonId, session });
          }
          return kanjis;
        })
        .catch(rethrowDuplicate);
      return { insertedCount: inserted.length };
    },

    /**
     * Xoá một chữ. Còn ai đang ôn nó thì chặn: xoá đi sẽ biến thẻ của người học
     * thành thẻ mồ côi không trả lời được. Chữ còn nằm trong bài học cũng chặn:
     * bài vẫn đếm ID đó vào tổng số chữ nên không bao giờ học đủ được.
     */
    async remove(id) {
      if (await srs.hasCardsForItem({ itemType: ITEM_TYPE, itemId: id })) {
        throw ApiError.conflict('Không thể xoá Kanji này vì vẫn còn người học đang ôn tập nó.', {
          code: 'KANJI_IN_REVIEW',
        });
      }
      const lessons = await repository.findLessonsUsing(id);
      if (lessons.length > 0) {
        const titles = lessons.map((lesson) => lesson.title);
        throw ApiError.conflict(`Không thể xoá Kanji này vì chữ đang thuộc bài học: ${titles.join(', ')}.`, {
          code: 'KANJI_IN_LESSON',
          details: { lessons: titles },
        });
      }
      if (!(await repository.deleteById(id))) throw kanjiNotFound();
    },
  };
};

export const kanjiService = createKanjiService();

export default kanjiService;
