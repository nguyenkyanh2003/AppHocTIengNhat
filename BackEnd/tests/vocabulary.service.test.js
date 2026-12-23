import assert from 'node:assert/strict';
import test from 'node:test';

import { createVocabularyService } from '../src/modules/vocabulary/vocabulary.service.js';

const VOCABULARY = { _id: 'v1', word: '学生', level: 'N5' };

/** Repository giả: chỉ trả về dữ liệu đã dựng sẵn và ghi lại lời gọi. */
const fakeVocabularyRepository = (overrides = {}) => {
  const calls = [];
  const base = {
    calls,
    findPage: async (args) => {
      calls.push(['findPage', args]);
      return [VOCABULARY];
    },
    count: async (filter) => {
      calls.push(['count', filter]);
      return 1;
    },
    findAll: async (args) => {
      calls.push(['findAll', args]);
      return [];
    },
    findDetailById: async (id) => {
      calls.push(['findDetailById', id]);
      return VOCABULARY;
    },
    findById: async (id) => {
      calls.push(['findById', id]);
      return VOCABULARY;
    },
    findPopulatedById: async (id) => ({ ...VOCABULARY, _id: id }),
    create: async (payload) => ({ _id: 'new-id', ...payload }),
    updateById: async (id, data) => ({ _id: id, ...data }),
    deleteById: async () => VOCABULARY,
    insertMany: async (rows) => rows,
    findExistingWords: async () => [],
    lessonExists: async () => true,
    findKanjiByCharacters: async () => [],
    findRelated: async () => [],
  };

  return { ...base, ...overrides, calls };
};

const fakeSrsRepository = (overrides = {}) => ({
  findLearnedItemIds: async () => [],
  findProgress: async () => null,
  ensureProgress: async ({ initial, ...payload }) => ({
    progress: { _id: 'p1', ...payload, ...initial },
    created: true,
  }),
  deleteProgress: async () => 1,
  hasCardsForItem: async () => false,
  ...overrides,
});

/** Không có mục tiêu học tập nào để xét — test không chạm MongoDB. */
const NO_GOALS = Object.freeze({ recordReached: async () => [] });
const NO_BADGES = Object.freeze({ awardEarnedAchievements: async () => [] });
const DIRECT_UNIT_OF_WORK = Object.freeze({ run: (fn) => fn({ session: 'session' }) });

/** Ghi lại mọi lần đồng bộ mảng nội dung của bài học. */
const recordingLessonContent = () => {
  const calls = [];
  const record = (name) => async (args) => { calls.push([name, args]); };
  return { calls, attach: record('attach'), detach: record('detach'), move: record('move') };
};

const buildService = ({ repository, srs, importer, goals, streak, unitOfWork, lessonContent } = {}) =>
  createVocabularyService({
    vocabularyRepository: repository ?? fakeVocabularyRepository(),
    srsRepository: srs ?? fakeSrsRepository(),
    goals: goals ?? NO_GOALS,
    streak: streak ?? NO_BADGES,
    unitOfWork: unitOfWork ?? DIRECT_UNIT_OF_WORK,
    lessonContent: lessonContent ?? recordingLessonContent(),
    ...(importer ? { importer } : {}),
  });

test('danh sách tính skip/limit từ page và limit', async () => {
  const repository = fakeVocabularyRepository();
  const service = buildService({ repository });

  const result = await service.list({
    userId: 'u1',
    page: 3,
    limit: 20,
    sortBy: 'alphabet',
  });

  const [, findPageArgs] = repository.calls.find(([name]) => name === 'findPage');
  assert.equal(findPageArgs.skip, 40);
  assert.equal(findPageArgs.limit, 20);
  assert.deepEqual(findPageArgs.sort, { word: 1, _id: 1 });
  assert.deepEqual(result, { items: [VOCABULARY], page: 3, limit: 20, total: 1 });
});

test('sort mặc định là mới nhất theo _id vì model không có createdAt', async () => {
  const repository = fakeVocabularyRepository();
  const service = buildService({ repository });

  await service.list({ userId: 'u1', page: 1, limit: 20 });

  const [, findPageArgs] = repository.calls.find(([name]) => name === 'findPage');
  assert.deepEqual(findPageArgs.sort, { _id: -1 });
});

/**
 * Nhiều từ cùng cấp, cùng mặt chữ, mà MongoDB không giữ thứ tự giữa các mục bằng
 * nhau: thiếu `_id` ở cuối thì lật trang có thể lặp từ này và sót từ khác.
 */
test('mọi kiểu sắp xếp đều kết thúc bằng _id để lật trang không lặp, không sót', async () => {
  for (const sortBy of ['alphabet', 'difficulty', 'newest']) {
    const repository = fakeVocabularyRepository();
    await buildService({ repository }).list({ userId: 'u1', page: 1, limit: 20, sortBy });

    const [, { sort }] = repository.calls.find(([name]) => name === 'findPage');
    assert.equal(Object.keys(sort).at(-1), '_id', `sortBy=${sortBy}`);
  }
});

test('lọc "đã học" được đẩy vào filter, và count dùng đúng filter đó', async () => {
  const repository = fakeVocabularyRepository();
  const srs = fakeSrsRepository({
    findLearnedItemIds: async () => ['v1', 'v2'],
  });
  const service = buildService({ repository, srs });

  await service.list({
    userId: 'u1',
    page: 1,
    limit: 20,
    level: 'N5',
    studyStatus: 'learned',
  });

  const expectedFilter = { level: 'N5', _id: { $in: ['v1', 'v2'] } };
  const [, findPageArgs] = repository.calls.find(([name]) => name === 'findPage');
  const [, countFilter] = repository.calls.find(([name]) => name === 'count');

  assert.deepEqual(findPageArgs.filter, expectedFilter);
  assert.deepEqual(
    countFilter,
    expectedFilter,
    'total phải đếm trên tập đã lọc, nếu không phân trang sẽ sai',
  );
});

test('lọc "chưa học" loại bỏ các item đã học', async () => {
  const repository = fakeVocabularyRepository();
  const srs = fakeSrsRepository({ findLearnedItemIds: async () => ['v1'] });
  const service = buildService({ repository, srs });

  await service.list({
    userId: 'u1',
    page: 1,
    limit: 20,
    studyStatus: 'unlearned',
  });

  const [, findPageArgs] = repository.calls.find(([name]) => name === 'findPage');
  assert.deepEqual(findPageArgs.filter, { _id: { $nin: ['v1'] } });
});

test('không lọc trạng thái học thì không hỏi SRS', async () => {
  let asked = false;
  const srs = fakeSrsRepository({
    findLearnedItemIds: async () => {
      asked = true;
      return [];
    },
  });

  await buildService({ srs }).list({ userId: 'u1', page: 1, limit: 20 });

  assert.equal(asked, false);
});

test('tìm kiếm khớp word/hiragana/meaning và escape ký tự regex', async () => {
  const repository = fakeVocabularyRepository();
  const service = buildService({ repository });

  await service.search({ keyword: 'a.b', level: 'N5' });

  const [, args] = repository.calls.find(([name]) => name === 'findAll');
  assert.equal(args.filter.level, 'N5');
  assert.equal(args.filter.$or.length, 3);
  assert.equal(args.filter.$or[0].word.source, 'a\\.b');
  assert.equal(args.filter.$or[0].word.test('xAxbx'), false);
});

test('danh sách rỗng vẫn là danh sách, không phải lỗi', async () => {
  const repository = fakeVocabularyRepository({ findAll: async () => [] });
  const service = buildService({ repository });

  assert.deepEqual(await service.search({ keyword: 'không có' }), []);
});

test('chi tiết từ vựng gắn trạng thái đã học', async () => {
  const learnedAt = new Date('2026-02-01T00:00:00.000Z');
  const srs = fakeSrsRepository({
    findProgress: async () => ({
      _id: 'p1',
      item_id: 'v1',
      item_type: 'Vocabulary',
      box: 3,
      streak: 2,
      next_review: new Date('2026-02-08T00:00:00.000Z'),
      createdAt: learnedAt,
    }),
  });

  const detail = await buildService({ srs }).getById({ id: 'v1', userId: 'u1' });

  assert.equal(detail.isLearned, true);
  assert.equal(detail.reviewBox, 3);
  assert.equal(detail.learnedAt, learnedAt);
  assert.deepEqual(detail.srs_progress, {
    _id: 'p1',
    item_id: 'v1',
    item_type: 'Vocabulary',
    box: 3,
    next_review: '2026-02-08T00:00:00.000Z',
    streak: 2,
  });
});

test('chi tiết từ vựng chưa học có srs_progress null', async () => {
  const detail = await buildService().getById({ id: 'v1', userId: 'u1' });
  assert.equal(detail.srs_progress, null);
});

test('chi tiết từ vựng không tồn tại trả về lỗi 404', async () => {
  const repository = fakeVocabularyRepository({ findDetailById: async () => null });

  await assert.rejects(
    () => buildService({ repository }).getById({ id: 'v404', userId: 'u1' }),
    (error) => error.status === 404,
  );
});

test('tạo từ vựng kiểm tra bài học tồn tại', async () => {
  const repository = fakeVocabularyRepository({ lessonExists: async () => false });

  await assert.rejects(
    () => buildService({ repository }).create({ lesson: 'l404', word: 'a' }),
    (error) => error.status === 404,
  );
});

test('cập nhật từ vựng không tồn tại trả về lỗi 404', async () => {
  const repository = fakeVocabularyRepository({ updateById: async () => null });

  await assert.rejects(
    () => buildService({ repository }).update('v404', { word: 'a' }),
    (error) => error.status === 404,
  );
});

test('danh sách lọc theo từ khoá cùng cấp độ, ngay ở truy vấn', async () => {
  const repository = fakeVocabularyRepository();

  await buildService({ repository }).list({ page: 1, limit: 20, level: 'N5', search: 'học' });

  const [, { filter }] = repository.calls.find(([name]) => name === 'findPage');
  assert.equal(filter.level, 'N5');
  assert.ok(filter.$or.length > 1, 'khớp từ, cách đọc hoặc nghĩa');
});

test('thêm từ vào bài thì bài liệt kê luôn từ đó; từ không thuộc bài nào vẫn thêm được', async () => {
  const lessonContent = recordingLessonContent();
  const service = buildService({ lessonContent });

  await service.create({ word: '本', lesson: 'l1' });
  await service.create({ word: '水' });

  assert.deepEqual(lessonContent.calls, [
    ['move', { kind: 'vocabulary', id: 'new-id', to: 'l1', session: 'session' }],
    ['move', { kind: 'vocabulary', id: 'new-id', to: undefined, session: 'session' }],
  ]);
});

test('đổi bài của từ thì chuyển mảng của cả hai bài; sửa nghĩa thì không đụng tới bài', async () => {
  const lessonContent = recordingLessonContent();
  const repository = fakeVocabularyRepository({ findById: async () => ({ ...VOCABULARY, lesson: 'l1' }) });
  const service = buildService({ repository, lessonContent });

  await service.update('v1', { meaning: 'học sinh' });
  await service.update('v1', { lesson: 'l2' });
  await service.update('v1', { lesson: null });

  assert.deepEqual(lessonContent.calls.map(([, { from, to }]) => [from, to]), [['l1', 'l2'], ['l1', null]]);
});

test('xoá từ: còn người ôn thì 409 và không xoá; xoá được thì gỡ khỏi mọi bài', async () => {
  const deleted = [];
  const repository = fakeVocabularyRepository({ deleteById: async (id) => { deleted.push(id); return VOCABULARY; } });

  await assert.rejects(
    buildService({ repository, srs: fakeSrsRepository({ hasCardsForItem: async () => true }) }).remove('v1'),
    { status: 409, code: 'VOCABULARY_IN_REVIEW' },
  );
  assert.deepEqual(deleted, []);

  const lessonContent = recordingLessonContent();
  await buildService({ repository, lessonContent }).remove('v1');
  assert.deepEqual(deleted, ['v1']);
  assert.deepEqual(lessonContent.calls, [['detach', { kind: 'vocabulary', id: 'v1', session: 'session' }]]);

  const gone = fakeVocabularyRepository({ deleteById: async () => null });
  await assert.rejects(buildService({ repository: gone }).remove('v404'), { status: 404 });
});

test('đánh dấu đã học tạo tiến độ box 1 khi chưa có', async () => {
  let ensured = null;
  const srs = fakeSrsRepository({
    ensureProgress: async (args) => {
      ensured = args;
      return { progress: { _id: 'p1', ...args.initial }, created: true };
    },
  });

  const result = await buildService({ srs }).markLearned({
    id: 'v1',
    userId: 'u1',
  });

  assert.equal(result.created, true);
  assert.equal(ensured.itemType, 'Vocabulary');
  assert.equal(ensured.initial.box, 1);
  assert.equal(ensured.initial.streak, 0);
  assert.ok(ensured.initial.next_review instanceof Date);
});

test('đánh dấu đã học lần nữa giữ nguyên lịch đã có', async () => {
  const srs = fakeSrsRepository({
    ensureProgress: async () => ({ progress: { _id: 'p1', box: 2 }, created: false }),
  });

  const result = await buildService({ srs }).markLearned({
    id: 'v1',
    userId: 'u1',
  });

  assert.equal(result.created, false);
  assert.equal(result.progress.box, 2);
  assert.equal(result.message, 'Từ vựng đã được đánh dấu là đã học.');
});

test('đánh dấu đã học xét mục tiêu ngay lúc đó; đánh dấu lại từ đã học thì không', async () => {
  // Nút "Đã học" ở màn Từ vựng không đi qua đường ghi hoạt động học, nên phải
  // tự xét mục tiêu — không thì mục tiêu từ vựng ghi hoàn thành trễ.
  const calls = [];
  const goals = { recordReached: async (args) => { calls.push(args); return []; } };
  let created = true;
  const srs = fakeSrsRepository({
    ensureProgress: async () => ({ progress: { _id: 'p1', box: 1 }, created }),
  });

  await buildService({ srs, goals }).markLearned({ id: 'v1', userId: 'u1' });
  created = false;
  await buildService({ srs, goals }).markLearned({ id: 'v1', userId: 'u1' });

  assert.deepEqual(calls, [{ userId: 'u1' }]);
});

test('đánh dấu đã học xét huy hiệu trong một transaction; đánh dấu lại từ đã học thì không', async () => {
  // Nút này không đi qua `recordActivity`: không tự xét thì huy hiệu từ vựng
  // đứng ở 10/10 mà vẫn khoá tới khi có một hoạt động học khác.
  const calls = [];
  const streak = {
    awardEarnedAchievements: async (userId, options) => {
      calls.push([userId, options]);
      return [];
    },
  };
  let created = true;
  const srs = fakeSrsRepository({
    ensureProgress: async () => ({ progress: { _id: 'p1', box: 1 }, created }),
  });

  await buildService({ srs, streak }).markLearned({ id: 'v1', userId: 'u1' });
  created = false;
  await buildService({ srs, streak }).markLearned({ id: 'v1', userId: 'u1' });

  assert.deepEqual(calls, [['u1', { session: 'session' }]]);
});

test('bỏ đánh dấu khi chưa có tiến độ trả về lỗi 404', async () => {
  const srs = fakeSrsRepository({ deleteProgress: async () => 0 });

  await assert.rejects(
    () => buildService({ srs }).unmarkLearned({ id: 'v1', userId: 'u1' }),
    (error) => error.status === 404,
  );
});

test('import Excel rỗng trả về lỗi 400', async () => {
  const importer = {
    readWorkbookRows: async () => [],
    toVocabularyRows: () => [],
  };

  await assert.rejects(
    () =>
      buildService({ importer }).importFromExcel({
        buffer: Buffer.from(''),
        lesson: 'l1',
        level: 'N5',
      }),
    (error) => error.status === 400,
  );
});

test('import Excel gắn lesson/level cho mọi dòng hợp lệ', async () => {
  const importer = {
    readWorkbookRows: async () => [{ TuVung: '本' }],
    toVocabularyRows: (rows, context) =>
      rows.map((row) => ({ word: row.TuVung, ...context })),
  };

  const inserted = await buildService({ importer }).importFromExcel({
    buffer: Buffer.from(''),
    lesson: 'l1',
    level: 'N5',
  });

  assert.deepEqual(inserted, [{ word: '本', lesson: 'l1', level: 'N5' }]);
});

const importerOf = (rows) => ({
  readWorkbookRows: async () => rows,
  toVocabularyRows: (sheet, context) => sheet.map((row) => ({ ...row, ...context })),
});

test('import Excel có từ đã có trong kho: từ chối cả tệp, nói rõ từ nào, không nhập dòng nào', async () => {
  // Trước đây insertMany ghi xong các dòng đứng trước dòng trùng rồi mới báo
  // "Dữ liệu đã tồn tại." — kho bị nhập một nửa mà không biết dòng nào.
  const inserted = [];
  const repository = fakeVocabularyRepository({
    findExistingWords: async (pairs) => pairs.filter((pair) => pair.word === '学校'),
    insertMany: async (rows) => inserted.push(...rows),
  });
  const importer = importerOf([
    { word: '先生', hiragana: 'せんせい' },
    { word: '学校', hiragana: 'がっこう' },
    { word: '学生', hiragana: 'がくせい' },
  ]);

  await assert.rejects(
    () => buildService({ repository, importer }).importFromExcel({ buffer: Buffer.from(''), lesson: 'l1', level: 'N5' }),
    (error) => error.status === 409 && /学校 \(がっこう\)/.test(error.message),
  );
  assert.deepEqual(inserted, []);
});

test('import Excel có một từ lặp hai lần trong tệp: báo trước khi ghi', async () => {
  const inserted = [];
  const repository = fakeVocabularyRepository({
    findExistingWords: async () => [],
    insertMany: async (rows) => inserted.push(...rows),
  });
  const importer = importerOf([
    { word: '先生', hiragana: 'せんせい' },
    { word: '先生', hiragana: 'せんせい' },
  ]);

  await assert.rejects(
    () => buildService({ repository, importer }).importFromExcel({ buffer: Buffer.from(''), lesson: 'l1', level: 'N5' }),
    (error) => error.status === 400 && /先生 \(せんせい\)/.test(error.message),
  );
  assert.deepEqual(inserted, []);
});

test('import Excel ghi mọi dòng trong một transaction', async () => {
  const sessions = [];
  const lessonContent = recordingLessonContent();
  const repository = fakeVocabularyRepository({
    findExistingWords: async () => [],
    insertMany: async (rows, { session } = {}) => {
      sessions.push(session);
      return rows.map((row, index) => ({ _id: `v${index}`, ...row }));
    },
  });

  await buildService({ repository, lessonContent, importer: importerOf([{ word: '本', hiragana: 'ほん' }]) })
    .importFromExcel({ buffer: Buffer.from(''), lesson: 'l1', level: 'N5' });

  assert.deepEqual(sessions, ['session']);
  assert.deepEqual(lessonContent.calls, [['attach', { kind: 'vocabulary', ids: ['v0'], lessonId: 'l1', session: 'session' }]]);
});

test('chi tiết từ vựng kèm phân tích chữ Hán và từ liên quan', async () => {
  const repository = fakeVocabularyRepository({
    findDetailById: async () => ({ _id: 'v1', word: '名前', hanviet: 'DANH TIỀN', level: 'N5' }),
    findRelated: async ({ characters }) => {
      assert.deepEqual(characters, ['名', '前']);
      return [{ _id: 'v2', word: '名刺' }];
    },
  });

  const detail = await buildService({ repository }).getById({ id: 'v1', userId: 'u1' });

  assert.deepEqual(detail.kanjiBreakdown.map((item) => item.hanviet), ['DANH', 'TIỀN']);
  assert.deepEqual(detail.relatedWords, [{ _id: 'v2', word: '名刺' }]);
});
