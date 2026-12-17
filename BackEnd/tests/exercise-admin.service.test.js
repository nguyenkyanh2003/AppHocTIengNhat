import assert from 'node:assert/strict';
import test from 'node:test';

import { createExerciseAdminService } from '../src/modules/exercise/exercise-admin.service.js';

const ID = '507f1f77bcf86cd799439011';
const LESSON = '507f1f77bcf86cd799439022';
const input = { lesson_id: LESSON, title: 'Ôn bài 1', level: 'N5', type: 'Từ vựng', questions: [] };

const build = (results = {}) => {
  const calls = [];
  const repository = new Proxy({}, {
    get: (_target, name) => async (args) => {
      calls.push([name, args]);
      const result = results[name];
      if (result instanceof Error) throw result;
      return typeof result === 'function' ? result(args) : result;
    },
  });
  return { calls, service: createExerciseAdminService({ repository }) };
};

const duplicateKey = () => Object.assign(new Error('E11000 duplicate key error'), { code: 11000 });

test('danh sách thấy cả bài đang ẩn, chỉ trả số câu chứ không kéo cả bộ câu hỏi', async () => {
  const { calls, service } = build({ findPage: [{ _id: ID, questions: [{}, {}] }], count: 21 });

  const page = await service.list({ page: 2, limit: 20 });

  assert.deepEqual(page, { items: [{ _id: ID, question_count: 2 }], total: 21, page: 2, limit: 20 });
  assert.deepEqual(calls[0], ['findPage', { filter: {}, skip: 20, limit: 20 }]);
});

test('danh sách lọc theo cấp độ, loại, bài học, trạng thái và tên', async () => {
  const { calls, service } = build({ findPage: [], count: 0 });

  await service.list({ page: 1, limit: 20, level: 'N5', type: 'Kanji', lesson: LESSON, status: 'hidden', search: 'bài (1)' });

  assert.deepEqual(calls[0][1].filter, {
    level: 'N5',
    type: 'Kanji',
    lesson_id: LESSON,
    is_active: false,
    title: { $regex: 'bài \\(1\\)', $options: 'i' },
  });
  assert.deepEqual(calls[1], ['count', calls[0][1].filter]);
});

test('thêm bài: bài học phải có thật; trùng tên trong cùng bài học là 409', async () => {
  const { calls, service } = build({ lessonExists: { _id: LESSON }, create: (doc) => ({ _id: ID, ...doc }) });
  assert.equal((await service.create(input))._id, ID);
  assert.deepEqual(calls, [['lessonExists', LESSON], ['create', input]]);

  const missing = build({ lessonExists: null });
  await assert.rejects(missing.service.create(input), { status: 404 });
  assert.deepEqual(missing.calls.map(([name]) => name), ['lessonExists']);

  const taken = build({ lessonExists: {}, create: duplicateKey() });
  await assert.rejects(taken.service.create(input), { status: 409, code: 'DUPLICATE_EXERCISE' });

  const broken = build({ lessonExists: {}, create: new Error('mất kết nối') });
  await assert.rejects(broken.service.create(input), /mất kết nối/);
});

test('sửa chỉ ghi trường được gửi, không đổi bài học thì không kiểm bài; không có là 404', async () => {
  const { calls, service } = build({ updateById: { _id: ID } });
  await service.update(ID, { is_active: false });
  assert.deepEqual(calls, [['updateById', { id: ID, set: { is_active: false } }]]);

  await assert.rejects(build({ updateById: null }).service.update(ID, { title: 'x' }), { status: 404 });
  await assert.rejects(build({ updateById: duplicateKey() }).service.update(ID, { title: 'x' }), { status: 409 });
});

test('bài đã có người nộp thì không xoá được, chỉ ẩn; chưa ai nộp thì xoá; không có là 404', async () => {
  const taken = build({ hasResults: { _id: 'r1' } });
  await assert.rejects(taken.service.remove(ID), { status: 409, code: 'EXERCISE_HAS_RESULTS' });
  assert.deepEqual(taken.calls.map(([name]) => name), ['hasResults']);

  const free = build({ hasResults: null, deleteById: { _id: ID } });
  await free.service.remove(ID);
  assert.deepEqual(free.calls.at(-1), ['deleteById', ID]);

  await assert.rejects(build({ hasResults: null, deleteById: null }).service.remove(ID), { status: 404 });
  await assert.rejects(build({ findById: null }).service.detail(ID), { status: 404 });
});
