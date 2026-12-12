import assert from 'node:assert/strict';
import test from 'node:test';

import { COURSE_ORDER, createGrammarRepository } from '../src/modules/grammar/grammar.repository.js';
import { EXAM_ORDER, createJlptRepository } from '../src/modules/jlpt/jlpt.repository.js';
import { createNewsRepository } from '../src/modules/news/news.repository.js';

/** Chuỗi truy vấn Mongoose giả: ghi lại từng bước, `lean()` trả [result]. */
const chainOf = (calls, result) => {
  const chain = new Proxy({}, {
    get: (_target, name) => (...args) => {
      calls.push([name, ...args]);
      return name === 'lean' ? Promise.resolve(result) : chain;
    },
  });
  return chain;
};

/** Model giả: mọi phương thức tĩnh (`find`, `findById`...) mở một chuỗi đã ghi lại. */
const modelOf = (calls, result) => new Proxy({}, {
  get: (_target, name) => (...args) => {
    calls.push([name, ...args]);
    return chainOf(calls, result);
  },
});

/** So hai giá trị như MongoDB khi sắp: thiếu trường (null) nhỏ hơn mọi chuỗi và số. */
const compareMongo = (a, b) => {
  if (a == null || b == null) return (a == null ? 0 : 1) - (b == null ? 0 : 1);
  return a < b ? -1 : a > b ? 1 : 0;
};
const valueAt = (doc, path) => path.split('.').reduce((value, key) => value?.[key], doc);
const sortLikeMongo = (docs, spec) =>
  [...docs].sort((a, b) => {
    for (const [path, direction] of Object.entries(spec)) {
      const order = compareMongo(valueAt(a, path), valueAt(b, path)) * direction;
      if (order !== 0) return order;
    }
    return 0;
  });

test('thứ tự giáo trình: N5 trước N1, trong cấp theo bài đầu tiên dạy mẫu, mẫu chưa gắn bài xếp cuối cấp', () => {
  const grammars = [
    { _id: 'g1', title: 'N4 ở bài N4 số 2', level: 'N4', lesson: { level: 'N4', order: 2 } },
    { _id: 'g2', title: 'N5 chưa gắn bài', level: 'N5' },
    { _id: 'g3', title: 'N5 ở bài 3', level: 'N5', lesson: { level: 'N5', order: 3 } },
    { _id: 'g4', title: 'N3 ở bài N3 số 1', level: 'N3', lesson: { level: 'N3', order: 1 } },
    { _id: 'g5', title: 'N5 ở bài 1', level: 'N5', lesson: { level: 'N5', order: 1 } },
    { _id: 'g6', title: 'N4 gặp sớm ở bài N5 số 20', level: 'N4', lesson: { level: 'N5', order: 20 } },
  ];

  assert.deepEqual(sortLikeMongo(grammars, COURSE_ORDER).map((grammar) => grammar.title), [
    'N5 ở bài 1',
    'N5 ở bài 3',
    'N5 chưa gắn bài',
    'N4 gặp sớm ở bài N5 số 20',
    'N4 ở bài N4 số 2',
    'N3 ở bài N3 số 1',
  ]);
});

test('trang theo giáo trình: lọc trước (để $text chạy được), nối bài học, sắp rồi mới cắt trang, trả lesson_id như populate', async () => {
  const pipelines = [];
  const repository = createGrammarRepository({
    Grammar: { aggregate: async (pipeline) => { pipelines.push(pipeline); return []; } },
    Lesson: { collection: { name: 'lessons' } },
  });
  const filter = { is_active: true, level: 'N5' };

  await repository.findPageInCourseOrder({ filter, skip: 20, limit: 10 });

  const [pipeline] = pipelines;
  const stages = pipeline.map((stage) => Object.keys(stage)[0]);
  assert.deepEqual(stages, ['$match', '$lookup', '$set', '$sort', '$skip', '$limit', '$set', '$unset']);
  assert.deepEqual(pipeline[0], { $match: filter });
  assert.equal(pipeline[1].$lookup.from, 'lessons');
  assert.deepEqual(pipeline[3], { $sort: COURSE_ORDER });
  assert.deepEqual([pipeline[4], pipeline[5]], [{ $skip: 20 }, { $limit: 10 }]);
  assert.deepEqual(pipeline[6].$set.lesson_id.$cond[1], { _id: '$lesson._id', title: '$lesson.title', level: '$lesson.level' });
  assert.equal(pipeline[6].$set.lesson_id.$cond[2], null);
});

test('mở chi tiết ngữ pháp chỉ đọc, không cộng lượt xem', async () => {
  const calls = [];
  const repository = createGrammarRepository({ Grammar: modelOf(calls, { _id: 'g1' }), Lesson: {} });

  assert.deepEqual(await repository.findActive('g1'), { _id: 'g1' });
  assert.deepEqual(calls[0], ['findOne', { _id: 'g1', is_active: true }]);
  assert.equal(calls.some(([name]) => /update/i.test(name)), false);
});

test('tin tức không trả nguồn mẫu và lượt xem gieo sẵn ở cả danh sách, chi tiết và tin liên quan', async () => {
  const calls = [];
  const repository = createNewsRepository({ News: modelOf(calls, []) });

  await repository.findPage({ filter: {}, skip: 0, limit: 5 });
  await repository.findById('n1');
  await repository.findRelated({ excludeId: 'n1', level: 'N4', limit: 3 });

  const selects = calls.filter(([name]) => name === 'select').map(([, fields]) => fields);
  assert.deepEqual(selects, ['-source -views', '-source -views', '-source -views']);
  assert.equal(calls.some(([name]) => /update/i.test(name)), false, 'đọc bài không ghi gì');
});

test('mở đề JLPT không còn ghi lượt xem', () => {
  const repository = createJlptRepository({ JLPT: {}, LearningHistory: {} });
  assert.equal('findPublishedAndCountView' in repository, false);
});

test('danh sách đề JLPT: N5 trước N1, trong một cấp đề mới trước', async () => {
  const exams = [
    { _id: 'e1', title: 'N1 2024', level: 'N1', year: 2024, month: 7 },
    { _id: 'e2', title: 'N5 2023', level: 'N5', year: 2023, month: 12 },
    { _id: 'e3', title: 'N3 2025', level: 'N3', year: 2025, month: 7 },
    { _id: 'e4', title: 'N5 2025', level: 'N5', year: 2025, month: 7 },
  ];
  assert.deepEqual(sortLikeMongo(exams, EXAM_ORDER).map((exam) => exam.title), ['N5 2025', 'N5 2023', 'N3 2025', 'N1 2024']);

  const calls = [];
  const repository = createJlptRepository({ JLPT: modelOf(calls, []), LearningHistory: {} });
  await repository.findPublishedPage({ filter: {}, skip: 0, limit: 10 });
  assert.deepEqual(calls.find(([name]) => name === 'sort'), ['sort', EXAM_ORDER]);
});
