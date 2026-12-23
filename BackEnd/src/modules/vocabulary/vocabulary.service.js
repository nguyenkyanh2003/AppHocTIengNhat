import { ApiError } from '../../shared/http/api-error.js';
import { escapeRegExp } from '../../shared/utils/regexp.js';
import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';
import { goalService } from '../goals/goal.service.js';
import { lessonContentRepository } from '../lessons/lesson-content.repository.js';
import { toSrsProgressDto } from '../srs/srs.dto.js';
import { initialProgress } from '../srs/srs-scheduling.js';
import { srsRepository } from '../srs/srs.repository.js';
import { streakService } from '../streaks/streak.service.js';
import { vocabularyRepository } from './vocabulary.repository.js';
import { buildSets, levelOfSetId } from './vocabulary-sets.js';
import { buildKanjiBreakdown, kanjiCharacters } from './vocabulary-kanji.js';
import { readWorkbookRows, toVocabularyRows } from './vocabulary-import.service.js';

const RELATED_LIMIT = 6;
const CONTENT_KIND = 'vocabulary';
const ITEM_TYPE = 'Vocabulary';

/**
 * `Vocabulary` không bật `timestamps`, nên `createdAt` không tồn tại và sort
 * theo nó không có tác dụng. `_id` của MongoDB đã mã hoá thời điểm tạo, nên
 * sort giảm dần theo `_id` chính là "mới nhất trước".
 *
 * Kiểu nào cũng phải kết thúc bằng `_id`: hàng nghìn từ cùng `level` và nhiều từ
 * cùng `word`, mà MongoDB không giữ thứ tự giữa các mục bằng nhau, nên thiếu nó
 * thì lật trang lặp từ này và sót từ khác.
 */
const SORT_OPTIONS = Object.freeze({
  alphabet: { word: 1, _id: 1 },
  difficulty: { level: -1, _id: 1 },
  newest: { _id: -1 },
});

const sortFor = (sortBy) => SORT_OPTIONS[sortBy] ?? SORT_OPTIONS.newest;

/** Một từ được nhận diện bằng cặp (mặt chữ, cách đọc), đúng như index unique của model. */
const wordKey = ({ word, hiragana }) => `${word}\u0000${hiragana}`;
const wordLabel = ({ word, hiragana }) => `${word} (${hiragana})`;

const repeatedWords = (rows) => {
  const seen = new Set();
  const repeated = new Map();
  for (const row of rows) {
    const key = wordKey(row);
    if (seen.has(key)) repeated.set(key, row);
    seen.add(key);
  }
  return [...repeated.values()];
};

const buildKeywordFilter = (keyword) => {
  const pattern = new RegExp(escapeRegExp(keyword.trim()), 'i');
  return {
    $or: [{ word: pattern }, { hiragana: pattern }, { meaning: pattern }],
  };
};

/**
 * Rule nghiệp vụ của domain từ vựng.
 *
 * Service không biết `req`/`res` và không import model: mọi truy cập dữ liệu đi
 * qua repository được tiêm vào, nên test chỉ cần repository giả.
 */
export const createVocabularyService = ({
  vocabularyRepository: repository,
  srsRepository: srs,
  importer = { readWorkbookRows, toVocabularyRows },
  goals = goalService,
  streak = streakService,
  unitOfWork = defaultUnitOfWork,
  lessonContent = lessonContentRepository,
}) => {
  const requireLesson = async (id) => {
    if (id && !(await repository.lessonExists(id))) throw ApiError.notFound(`Không tìm thấy bài học ${id}.`);
  };

  /** Giới hạn danh sách theo trạng thái đã học của user, trước khi phân trang. */
  const applyStudyStatus = async (filter, { userId, studyStatus }) => {
    if (studyStatus !== 'learned' && studyStatus !== 'unlearned') return filter;

    const learnedIds = await srs.findLearnedItemIds({
      userId,
      itemType: ITEM_TYPE,
    });

    return {
      ...filter,
      _id:
        studyStatus === 'learned' ? { $in: learnedIds } : { $nin: learnedIds },
    };
  };

  const learnedIdSet = async (userId) =>
    new Set(await srs.findLearnedItemIds({ userId, itemType: ITEM_TYPE }));

  const setsOfLevel = async (level) =>
    buildSets(level, await repository.findSetFields(level));

  /** Bỏ `wordIds` khỏi bộ, thay bằng số từ và số từ user đã học. */
  const summarize = ({ wordIds, ...set }, learned) => ({
    ...set,
    wordCount: wordIds.length,
    learnedCount: wordIds.filter((id) => learned.has(id)).length,
  });

  return {
    async listSets({ userId, level }) {
      const [sets, learned] = await Promise.all([
        setsOfLevel(level),
        learnedIdSet(userId),
      ]);
      return sets.map((set) => summarize(set, learned));
    },

    async getSet({ userId, setId }) {
      const level = levelOfSetId(setId);
      const sets = level ? await setsOfLevel(level) : [];
      const set = sets.find((candidate) => candidate.id === setId);
      if (!set) throw ApiError.notFound('Không tìm thấy bộ từ vựng.');

      const [words, learned] = await Promise.all([
        repository.findByIdsInOrder(set.wordIds),
        learnedIdSet(userId),
      ]);

      return {
        ...summarize(set, learned),
        words: words.map((word) => ({
          ...word,
          isLearned: learned.has(String(word._id)),
        })),
      };
    },

    async list({ userId, page, limit, level, studyStatus, sortBy, search }) {
      const baseFilter = { ...(level && { level }), ...(search && buildKeywordFilter(search)) };
      const filter = await applyStudyStatus(baseFilter, { userId, studyStatus });

      const [items, total] = await Promise.all([
        repository.findPage({
          filter,
          sort: sortFor(sortBy),
          skip: (page - 1) * limit,
          limit,
        }),
        repository.count(filter),
      ]);

      return { items, page, limit, total };
    },

    search({ keyword, level }) {
      const filter = buildKeywordFilter(keyword);
      if (level) filter.level = level;

      return repository.findAll({ filter, sort: sortFor('newest') });
    },

    async getById({ id, userId }) {
      const vocabulary = await repository.findDetailById(id);
      if (!vocabulary) throw ApiError.notFound('Không tìm thấy từ vựng.');

      const characters = kanjiCharacters(vocabulary.word);
      const [progress, kanjiDocs, relatedWords] = await Promise.all([
        srs.findProgress({ userId, itemId: id, itemType: ITEM_TYPE }),
        repository.findKanjiByCharacters(characters),
        repository.findRelated({ vocabulary, characters, limit: RELATED_LIMIT }),
      ]);

      return {
        ...vocabulary,
        kanjiBreakdown: buildKanjiBreakdown(vocabulary, kanjiDocs),
        relatedWords,
        isLearned: !!progress,
        ...(progress
          ? { learnedAt: progress.createdAt, reviewBox: progress.box }
          : {}),
        // Lịch cá nhân đọc mới từ server, để màn chi tiết đặt lại được lịch của
        // thẻ chưa đến hạn mà không phải gọi mark-learned (spec SRS §4).
        srs_progress: progress ? toSrsProgressDto(progress) : null,
      };
    },

    listByLesson(lessonId) {
      return repository.findAll({
        filter: { lesson: lessonId },
        sort: sortFor('newest'),
      });
    },

    async create(payload) {
      await requireLesson(payload.lesson);
      const id = await unitOfWork.run(async ({ session }) => {
        const created = await repository.create(payload, { session });
        await lessonContent.move({ kind: CONTENT_KIND, id: created._id, to: payload.lesson, session });
        return created._id;
      });
      return repository.findPopulatedById(id);
    },

    /** Không gửi `lesson` thì từ ở nguyên bài cũ; gửi `null` là gỡ khỏi bài. */
    async update(id, payload) {
      const current = await repository.findById(id);
      if (!current) throw ApiError.notFound('Không tìm thấy từ vựng để cập nhật.');
      await requireLesson(payload.lesson);

      return unitOfWork.run(async ({ session }) => {
        const updated = await repository.updateById(id, payload, { session });
        if (!updated) throw ApiError.notFound('Không tìm thấy từ vựng để cập nhật.');
        if (payload.lesson !== undefined) {
          await lessonContent.move({ kind: CONTENT_KIND, id, from: current.lesson, to: payload.lesson, session });
        }
        return updated;
      });
    },

    /**
     * Còn ai đang ôn từ này thì chặn, như Kanji: xoá đi sẽ biến thẻ của người học
     * thành thẻ mồ côi. Xoá được thì gỡ luôn khỏi bài học đang liệt kê nó.
     */
    async remove(id) {
      if (await srs.hasCardsForItem({ itemType: ITEM_TYPE, itemId: id })) {
        throw ApiError.conflict('Không thể xoá từ này vì vẫn còn người học đang ôn tập nó.', {
          code: 'VOCABULARY_IN_REVIEW',
        });
      }
      await unitOfWork.run(async ({ session }) => {
        if (!(await repository.deleteById(id, { session }))) throw ApiError.notFound('Không tìm thấy từ vựng để xoá.');
        await lessonContent.detach({ kind: CONTENT_KIND, id, session });
      });
    },

    async importFromExcel({ buffer, lesson, level }) {
      await requireLesson(lesson);

      const sheetRows = await importer.readWorkbookRows(buffer);
      const rows = importer.toVocabularyRows(sheetRows, { lesson, level });

      if (rows.length === 0) {
        throw ApiError.badRequest(
          'File Excel rỗng hoặc thiếu cột bắt buộc (TuVung, Hiragana, NghiaTV).',
        );
      }

      // Trùng thì từ chối cả tệp và nói rõ từ nào: ghi tới dòng trùng rồi mới
      // báo lỗi thì kho bị nhập một nửa, sửa còn khó hơn nhập lại.
      const repeated = repeatedWords(rows);
      if (repeated.length > 0) {
        throw ApiError.badRequest(`Tệp có từ lặp lại: ${repeated.map(wordLabel).join(', ')}.`, {
          code: 'REPEATED_VOCABULARY',
        });
      }
      const taken = await repository.findExistingWords(rows.map(({ word, hiragana }) => ({ word, hiragana })));
      if (taken.length > 0) {
        throw ApiError.conflict(`Kho đã có các từ: ${taken.map(wordLabel).join(', ')}.`, {
          code: 'DUPLICATE_VOCABULARY',
        });
      }

      // Index unique (word, hiragana) là chỗ chặn cuối nếu hai lần nhập chạy cùng lúc;
      // transaction đảm bảo khi đó không dòng nào được ghi.
      return unitOfWork.run(async ({ session }) => {
        const inserted = await repository.insertMany(rows, { session });
        await lessonContent.attach({ kind: CONTENT_KIND, ids: inserted.map((word) => word._id), lessonId: lesson, session });
        return inserted;
      });
    },

    /**
     * Đánh dấu đã học: tạo tiến độ hộp 1, hoặc trả tiến độ đã có mà **không**
     * đổi lịch. Hai lần bấm đồng thời cũng chỉ ra một bản ghi.
     */
    async markLearned({ id, userId }) {
      const vocabulary = await repository.findById(id);
      if (!vocabulary) throw ApiError.notFound('Không tìm thấy từ vựng.');

      const { progress, created } = await srs.ensureProgress({
        userId,
        itemId: id,
        itemType: ITEM_TYPE,
        initial: initialProgress(),
      });
      // Nút này không đi qua đường ghi hoạt động học (`recordActivity`), nên tự
      // xét mục tiêu và huy hiệu: thêm một từ có thể vừa chạm mốc từ vựng.
      if (created) {
        await goals.recordReached({ userId });
        await unitOfWork.run(({ session }) => streak.awardEarnedAchievements(userId, { session }));
      }

      return {
        progress,
        created,
        message: created
          ? 'Đã đánh dấu từ vựng là đã học.'
          : 'Từ vựng đã được đánh dấu là đã học.',
      };
    },

    async unmarkLearned({ id, userId }) {
      const deletedCount = await srs.deleteProgress({
        userId,
        itemId: id,
        itemType: ITEM_TYPE,
      });

      if (deletedCount === 0) {
        throw ApiError.notFound('Không tìm thấy tiến độ để xoá.');
      }
    },
  };
};

export const vocabularyService = createVocabularyService({
  vocabularyRepository,
  srsRepository,
});

export default vocabularyService;
