import assert from 'node:assert/strict';
import test from 'node:test';

import { createGrammarService } from '../src/modules/grammar/grammar.service.js';

const ID = '507f1f77bcf86cd799439011';
const LESSON = '507f1f77bcf86cd799439022';

const duplicateKey = () => Object.assign(new Error('E11000 duplicate key error'), { code: 11000 });

/** Repository giả ghi lại mọi lời gọi; mỗi phương thức trả kết quả cho trước. */
const fakeRepository = (results = {}) => {
  const calls = [];
  const repository = new Proxy({}, {
    get: (_target, name) => async (args, options) => {
      calls.push(options === undefined ? [name, args] : [name, args, options]);
      const result = results[name];
      if (result instanceof Error) throw result;
      return typeof result === 'function' ? result(args) : result;
    },
  });
  return { calls, repository };
};

const TX = { session: 'tx' };

/** Service với transaction giả; `moves` ghi lại việc đồng bộ mảng ngữ pháp của bài học. */
const build = (results) => {
  const fake = fakeRepository(results);
  const moves = [];
  const service = createGrammarService({
    repository: fake.repository,
    unitOfWork: { run: (fn) => fn(TX) },
    lessonContent: { move: async (args) => { moves.push(args); } },
  });
  return { calls: fake.calls, moves, service };
};

test('danh sách chỉ lấy ngữ pháp đang hoạt động, lọc cấp độ và từ khoá, phân trang', async () => {
  const { calls, repository } = fakeRepository({ findPage: [{ title: 'が' }], count: 31 });
  const service = createGrammarService({ repository });

  const result = await service.list({ page: 2, limit: 10, level: 'N5', search: 'が?', sortBy: 'title' });

  assert.deepEqual(result, { items: [{ title: 'が' }], total: 31, page: 2, limit: 10 });
  // Khớp một phần chuỗi: `$text` chỉ khớp trọn "từ" ngăn bởi dấu cách, tiếng Nhật không có.
  const pattern = { $regex: 'が\\?', $options: 'i' };
  const filter = { is_active: true, level: 'N5', $or: [{ title: pattern }, { structure: pattern }, { meaning: pattern }] };
  assert.deepEqual(calls, [
    ['findPage', { filter, sort: { title: 1, _id: 1 }, skip: 10, limit: 10 }],
    ['count', filter],
  ]);
});

test('không chọn cách sắp xếp thì theo thứ tự giáo trình; không lọc gì thì chỉ còn điều kiện đang hoạt động', async () => {
  const { calls, repository } = fakeRepository({ findPageInCourseOrder: [], count: 0 });

  await createGrammarService({ repository }).list({ page: 2, limit: 20 });

  assert.deepEqual(calls[0], ['findPageInCourseOrder', { filter: { is_active: true }, skip: 20, limit: 20 }]);
});

test('chi tiết chỉ đọc, không cộng lượt xem; ngữ pháp đã xoá hoặc không có là 404', async () => {
  const found = fakeRepository({ findActive: { _id: ID } });
  assert.deepEqual(await createGrammarService(found).getDetail(ID), { _id: ID });
  assert.deepEqual(found.calls, [['findActive', ID]]);

  const missing = fakeRepository({ findActive: null });
  await assert.rejects(createGrammarService(missing).getDetail(ID), { status: 404 });
});

const input = {
  title: 'です / だ',
  structure: 'N + です',
  meaning: 'là',
  level: 'N5',
  examples: [],
  difficulty: 3,
  lessonID: LESSON,
  relatedGrammar: [ID],
};

test('thêm mới đổi tên trường của form sang tên trường của model', async () => {
  const { calls, moves, service } = build({ reviveInactive: null, create: (doc) => ({ _id: 'g1', ...doc }) });

  const result = await service.create(input);

  const document = {
    title: 'です / だ', structure: 'N + です', meaning: 'là', level: 'N5', examples: [], difficulty: 3,
    lesson_id: LESSON, related_grammar: [ID],
  };
  assert.deepEqual(calls, [
    ['reviveInactive', { level: 'N5', title: 'です / だ', set: document }, TX],
    ['create', document, TX],
  ]);
  assert.deepEqual(moves, [{ kind: 'grammar', id: 'g1', to: LESSON, session: 'tx' }], 'bài học liệt kê luôn ngữ pháp mới');
  assert.deepEqual(result, { grammar: { _id: 'g1', ...document }, revived: false });
});

test('thêm lại đúng ngữ pháp đã xoá mềm thì khôi phục bản đó, giữ `_id` để tiến độ học nối lại', async () => {
  const { calls, service } = build({ reviveInactive: { _id: ID, title: 'です / だ' } });

  const result = await service.create({ title: 'です / だ', level: 'N5' });

  assert.deepEqual(result, { grammar: { _id: ID, title: 'です / だ' }, revived: true });
  assert.equal(calls.some(([name]) => name === 'create'), false);
});

test('trường không gửi không được ghi thành undefined đè lên nội dung cũ', async () => {
  const { calls, service } = build({ reviveInactive: { _id: ID } });

  await service.create({ title: 'は', level: 'N5', notes: undefined, lessonID: undefined });

  assert.deepEqual(calls[0][1].set, { title: 'は', level: 'N5' });
});

test('trùng ngữ pháp đang hoạt động là 409 có tên và cấp độ, không phải 500', async () => {
  const { service } = build({ reviveInactive: null, create: duplicateKey() });

  await assert.rejects(service.create(input), (error) => {
    assert.equal(error.status, 409);
    assert.equal(error.code, 'DUPLICATE_GRAMMAR');
    assert.match(error.message, /です \/ だ/);
    assert.match(error.message, /N5/);
    return true;
  });
});

test('lỗi khác của DB đi ra nguyên vẹn để thành 500', async () => {
  const { service } = build({ reviveInactive: null, create: new Error('mất kết nối') });

  await assert.rejects(service.create(input), /mất kết nối/);
});

test('sửa chỉ ghi trường được gửi; bỏ trống bài học là gỡ khỏi bài cũ', async () => {
  const { calls, moves, service } = build({ findLessonId: LESSON, updateById: { _id: ID } });

  await service.update(ID, { meaning: 'là (lịch sự)', lessonID: null });
  await service.update(ID, { meaning: 'là' });

  assert.deepEqual(calls.filter(([name]) => name === 'updateById'), [
    ['updateById', { id: ID, set: { meaning: 'là (lịch sự)', lesson_id: null } }, TX],
    ['updateById', { id: ID, set: { meaning: 'là' } }, TX],
  ]);
  assert.deepEqual(moves, [{ kind: 'grammar', id: ID, from: LESSON, to: null, session: 'tx' }], 'không gửi bài học thì không đụng tới bài');
});

test('sửa ngữ pháp không có là 404; đổi tên trùng ngữ pháp khác là 409', async () => {
  const missing = build({ findLessonId: undefined });
  await assert.rejects(missing.service.update(ID, { title: 'は' }), { status: 404 });

  const duplicate = build({ findLessonId: null, updateById: duplicateKey() });
  await assert.rejects(duplicate.service.update(ID, { title: 'は' }), { status: 409, code: 'DUPLICATE_GRAMMAR' });
});

test('xoá là xoá mềm; ngữ pháp không có là 404', async () => {
  const { calls, repository } = fakeRepository({ deactivate: { _id: ID } });
  await createGrammarService({ repository }).remove(ID);
  assert.deepEqual(calls, [['deactivate', ID]]);

  const missing = fakeRepository({ deactivate: null });
  await assert.rejects(createGrammarService(missing).remove(ID), { status: 404 });
});
