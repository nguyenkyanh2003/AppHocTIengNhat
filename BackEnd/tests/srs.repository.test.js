import assert from 'node:assert/strict';
import test from 'node:test';

import mongoose from 'mongoose';

import SRSProgress from '../model/SRSProgress.js';
import { ITEM_TYPES } from '../src/modules/srs/srs-scheduling.js';
import { createSrsRepository } from '../src/modules/srs/srs.repository.js';

const USER_ID = '64b7f0c2a1b2c3d4e5f60700';

/**
 * Model giả ghi lại lệnh **cùng đối số** — lỗi của tầng này là sai tên trường,
 * sai toán tử hay quên `session`, mà test chỉ kiểm "có được gọi" không bắt được.
 */
const fakeModel = ({ result = null, createError = null, afterCreateError = null } = {}) => {
  const calls = [];
  const chain = (rows) => {
    const self = {
      sort: (arg) => (calls.push(['sort', arg]), self),
      limit: (arg) => (calls.push(['limit', arg]), self),
      select: (arg) => (calls.push(['select', arg]), self),
      session: (arg) => (calls.push(['session', arg]), self),
      lean: async () => rows,
    };
    return self;
  };
  let created = false;
  return {
    calls,
    find: (filter) => (calls.push(['find', filter]), chain(Array.isArray(result) ? result : [])),
    findOne: (filter) => (calls.push(['findOne', filter]), chain(created ? afterCreateError : result)),
    create: async (doc) => {
      calls.push(['create', doc]);
      created = true;
      if (createError) throw createError;
      return { toObject: () => ({ _id: 'p1', ...doc }) };
    },
    findOneAndUpdate: async (filter, update, options) => {
      calls.push(['findOneAndUpdate', filter, update, options]);
      return result;
    },
    countDocuments: async (filter) => (calls.push(['countDocuments', filter]), 3),
    aggregate: async (pipeline) => (calls.push(['aggregate', pipeline]), []),
    deleteOne: async (filter) => (calls.push(['deleteOne', filter]), { deletedCount: 1 }),
    exists: (filter) => (calls.push(['exists', filter]), chain({ _id: 'v1' })),
  };
};

const repositoryWith = (model, content = fakeModel()) =>
  createSrsRepository({ SRSProgress: model, contentModels: { Vocabulary: content } });

test('due batch filters by user, type and due time, excluding cards by card id before sort and limit', async () => {
  const model = fakeModel();
  const now = new Date('2026-09-20T00:00:00Z');

  await repositoryWith(model).findDueBatch({
    userId: 'u1',
    itemType: 'Vocabulary',
    now,
    excludeCardIds: ['a', 'b'],
    limit: 20,
  });

  assert.deepEqual(model.calls, [
    [
      'find',
      { user: 'u1', item_type: 'Vocabulary', next_review: { $lte: now }, _id: { $nin: ['a', 'b'] } },
    ],
    ['sort', { next_review: 1, _id: 1 }],
    ['limit', 20],
  ]);
});

test('compare-and-set matches the state that was read, requires due for reviews and never upserts', async () => {
  const model = fakeModel({ result: { _id: 'p1' } });
  const progress = { _id: 'p1', user: 'u1', item_id: 'v1', item_type: 'Vocabulary', box: 2, streak: 1 };
  const expected = new Date('2026-09-19T00:00:00Z');
  const now = new Date('2026-09-20T00:00:00Z');
  const next = { box: 3, streak: 2, next_review: new Date('2026-09-27T00:00:00Z') };

  await repositoryWith(model).compareAndSet({ progress, expectedNextReview: expected, dueBy: now, next, session: 's' });
  await repositoryWith(model).compareAndSet({ progress, expectedNextReview: expected, next });

  const [[, reviewFilter, update, options], [, resetFilter]] = model.calls;
  assert.deepEqual(reviewFilter, { ...progress, next_review: { $eq: expected, $lte: now } });
  assert.deepEqual(update, { $set: next });
  assert.equal(options.upsert, undefined);
  assert.equal(options.returnDocument, 'after');
  assert.equal(options.session, 's');
  assert.deepEqual(resetFilter, { ...progress, next_review: expected });
});

test('ensure progress creates once and reads back the winner after a duplicate key', async () => {
  const winner = { _id: 'p-winner', box: 1 };
  const duplicate = Object.assign(new Error('E11000'), { code: 11000 });
  const model = fakeModel({ createError: duplicate, afterCreateError: winner });
  const initial = { box: 1, streak: 0, next_review: new Date('2026-09-21T00:00:00Z') };

  const result = await repositoryWith(model).ensureProgress({
    userId: 'u1',
    itemId: 'v1',
    itemType: 'Vocabulary',
    initial,
  });

  assert.deepEqual(result, { progress: winner, created: false });
  const [, doc] = model.calls.find(([name]) => name === 'create');
  assert.deepEqual(doc, { user: 'u1', item_id: 'v1', item_type: 'Vocabulary', ...initial });
});

test('ensure progress keeps an existing schedule untouched', async () => {
  const existing = { _id: 'p1', box: 4 };
  const model = fakeModel({ result: existing });

  const result = await repositoryWith(model).ensureProgress({
    userId: 'u1',
    itemId: 'v1',
    itemType: 'Vocabulary',
    initial: { box: 1, streak: 0, next_review: new Date() },
  });

  assert.deepEqual(result, { progress: existing, created: false });
  assert.equal(model.calls.some(([name]) => name === 'create'), false);
});

test('box counts cast the user id, because aggregate does not', async () => {
  const model = fakeModel();

  await repositoryWith(model).countByBox({ userId: USER_ID, itemType: 'Vocabulary' });

  const [[, pipeline]] = model.calls;
  assert.ok(pipeline[0].$match.user instanceof mongoose.Types.ObjectId);
  assert.equal(String(pipeline[0].$match.user), USER_ID);
});

test('forecast groups due cards by calendar day in the given time zone and casts the user id', async () => {
  const model = fakeModel();
  const until = new Date('2026-09-26T17:00:00Z');

  await repositoryWith(model).countDueByDay({ userId: USER_ID, itemType: 'Kanji', until, timeZone: 'Asia/Ho_Chi_Minh' });

  const [[, pipeline]] = model.calls;
  assert.ok(pipeline[0].$match.user instanceof mongoose.Types.ObjectId);
  assert.deepEqual({ ...pipeline[0].$match, user: undefined }, {
    user: undefined,
    item_type: 'Kanji',
    next_review: { $lt: until },
  });
  assert.deepEqual(pipeline[1], {
    $group: {
      _id: { $dateToString: { format: '%Y-%m-%d', date: '$next_review', timezone: 'Asia/Ho_Chi_Minh' } },
      count: { $sum: 1 },
    },
  });
});

test('the next-24h count excludes cards already due', async () => {
  const model = fakeModel();
  const after = new Date('2026-09-20T03:00:00Z');
  const until = new Date('2026-09-21T03:00:00Z');

  await repositoryWith(model).countDueBetween({ userId: 'u1', after, until });

  assert.deepEqual(model.calls, [['countDocuments', { user: 'u1', next_review: { $gt: after, $lte: until } }]]);
});

test('content for a batch is read in one query, and nothing is queried for an empty batch', async () => {
  const content = fakeModel({ result: [{ _id: 'v1' }] });
  const repository = repositoryWith(fakeModel(), content);

  assert.deepEqual(await repository.findContentByIds({ itemType: 'Vocabulary', ids: [] }), []);
  assert.equal(content.calls.length, 0);

  await repository.findContentByIds({ itemType: 'Vocabulary', ids: ['v1', 'v2'] });
  assert.deepEqual(content.calls[0], ['find', { _id: { $in: ['v1', 'v2'] } }]);
});

test('delete only touches the current user card', async () => {
  const model = fakeModel();

  assert.equal(await repositoryWith(model).deleteProgress({ userId: 'u1', itemId: 'v1', itemType: 'Vocabulary' }), 1);
  assert.deepEqual(model.calls[0], ['deleteOne', { user: 'u1', item_id: 'v1', item_type: 'Vocabulary' }]);
});

test('due batch without a type filter reads every card type, still most overdue first', async () => {
  const model = fakeModel();
  const now = new Date('2026-09-20T00:00:00Z');

  await repositoryWith(model).findDueBatch({ userId: 'u1', now, limit: 20 });

  assert.deepEqual(model.calls, [
    ['find', { user: 'u1', next_review: { $lte: now } }],
    ['sort', { next_review: 1, _id: 1 }],
    ['limit', 20],
  ]);
});

test('due counts per type cast the user id and group by item_type', async () => {
  const model = fakeModel();
  const now = new Date('2026-09-20T00:00:00Z');

  await repositoryWith(model).countDueByType({ userId: USER_ID, now });

  const [[, pipeline]] = model.calls;
  assert.ok(pipeline[0].$match.user instanceof mongoose.Types.ObjectId);
  assert.deepEqual(pipeline[0].$match.next_review, { $lte: now });
  assert.deepEqual(pipeline.slice(1), [{ $group: { _id: '$item_type', count: { $sum: 1 } } }]);
});

test('kanji card content is read from the Kanji model with the fields a card face needs', async () => {
  const vocabulary = fakeModel();
  const kanji = fakeModel({ result: [{ _id: 'k1' }] });
  const repository = createSrsRepository({
    SRSProgress: fakeModel(),
    contentModels: { Vocabulary: vocabulary, Kanji: kanji },
  });

  await repository.findContentByIds({ itemType: 'Kanji', ids: ['k1'] });

  assert.equal(vocabulary.calls.length, 0);
  assert.deepEqual(kanji.calls, [
    ['find', { _id: { $in: ['k1'] } }],
    ['select', 'character hanviet onyomi kunyomi meaning level examples'],
  ]);
});

test('checking whether anyone still reviews an item looks across all users, by type', async () => {
  const calls = [];
  const model = {
    exists: async (filter) => (calls.push(filter), filter.item_id === 'k1' ? { _id: 'p1' } : null),
  };
  const repository = repositoryWith(model);

  assert.equal(await repository.hasCardsForItem({ itemType: 'Kanji', itemId: 'k1' }), true);
  assert.equal(await repository.hasCardsForItem({ itemType: 'Kanji', itemId: 'k2' }), false);
  assert.deepEqual(calls[0], { item_id: 'k1', item_type: 'Kanji' });
});

test('card count of one type belongs to the current user', async () => {
  const model = fakeModel();

  assert.equal(await repositoryWith(model).countCards({ userId: 'u1', itemType: 'Kanji' }), 3);
  assert.deepEqual(model.calls[0], ['countDocuments', { user: 'u1', item_type: 'Kanji' }]);
});

test('exercise question cards read their faces from the exercise that holds them, keeping the asked questions only', async () => {
  const exercises = fakeModel({
    result: [{
      _id: 'e1',
      title: 'Nghĩa từ bài 2',
      level: 'N5',
      questions: [
        { _id: 'q1', content: 'câu 1', answers: [{ content: 'a', is_correct: true }], explanation: 'vì thế' },
        { _id: 'q2', content: 'câu 2', answers: [] },
      ],
    }],
  });
  const repository = createSrsRepository({
    SRSProgress: fakeModel(),
    contentModels: { Vocabulary: fakeModel(), Kanji: fakeModel(), ExerciseQuestion: exercises },
  });

  const items = await repository.findContentByIds({ itemType: 'ExerciseQuestion', ids: ['q1'] });

  assert.deepEqual(items, [{
    _id: 'q1',
    content: 'câu 1',
    answers: [{ content: 'a', is_correct: true }],
    explanation: 'vì thế',
    level: 'N5',
    exercise_title: 'Nghĩa từ bài 2',
  }]);
  // Bài đang ẩn thì câu của nó không còn cho người học thấy.
  assert.deepEqual(exercises.calls, [
    ['find', { 'questions._id': { $in: ['q1'] }, is_active: true }],
    ['select', 'title level questions'],
  ]);

  const session = { id: 's' };
  assert.equal(await repository.contentExists({ itemType: 'ExerciseQuestion', itemId: 'q1', session }), true);
  assert.deepEqual(exercises.calls.slice(2), [
    ['exists', { 'questions._id': 'q1', is_active: true }],
    ['session', session],
  ]);
});

test('adding many cards upserts each one and never touches a card that already exists', async () => {
  const writes = [];
  const model = { bulkWrite: async (operations, options) => (writes.push([operations, options]), { upsertedCount: 1 }) };
  const initial = { box: 1, streak: 0, next_review: new Date('2026-12-20T05:00:00.000Z') };

  const added = await repositoryWith(model).ensureManyProgress({
    userId: 'u1', itemIds: ['q1', 'q2'], itemType: 'ExerciseQuestion', initial,
  });

  assert.equal(added, 1);
  const [operations, options] = writes[0];
  assert.deepEqual(options, { ordered: false });
  assert.deepEqual(operations.map((operation) => operation.updateOne), ['q1', 'q2'].map((id) => ({
    filter: { user: 'u1', item_id: id, item_type: 'ExerciseQuestion' },
    update: { $setOnInsert: initial },
    upsert: true,
  })));
});

test('every schedulable item type is accepted by the model and has card content', () => {
  const allowed = SRSProgress.schema.path('item_type').enumValues;

  assert.deepEqual([...ITEM_TYPES].sort(), [...allowed].sort());
});
