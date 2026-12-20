import assert from 'node:assert/strict';
import test from 'node:test';

import { createFlashcardService } from '../src/modules/flashcards/flashcard.service.js';
import { createDeckTree } from '../src/modules/flashcards/flashcard.tree.js';
import { ApiError } from '../src/shared/http/api-error.js';

const DECK = { _id: 'd1', title: 'N5', user: 'u1', cards: [], total_cards: 0 };
/** Vị trí của một bộ đứng riêng. */
const ALONE = { deck_count: 0, tree_cards: 0, path: [], children: [] };

const fakeRepository = (overrides = {}) => {
  const results = { findOutline: [DECK], ...overrides };
  const calls = [];
  const repository = new Proxy({}, {
    get: (_target, name) => async (args) => {
      calls.push([name, args]);
      const result = results[name];
      return typeof result === 'function' ? result(args) : result;
    },
  });
  return { calls, repository };
};

const build = (results) => {
  const fake = fakeRepository(results);
  return { ...fake, service: createFlashcardService({ repository: fake.repository }) };
};

const writes = (calls) => calls.filter(([name]) => name !== 'findOutline');

const notFound = (message) => (error) => {
  assert.ok(error instanceof ApiError);
  assert.equal(error.status, 404);
  assert.match(error.message, message);
  return true;
};

/** Bài 28 › { Phần nghe, Từ vựng › Động từ }, và một bộ lẻ "Khác". */
const OUTLINE = [
  { _id: 'bai28', title: 'Bài 28', parent: null, total_cards: 0 },
  { _id: 'nghe', title: 'Phần nghe', parent: 'bai28', total_cards: 6 },
  { _id: 'tuvung', title: 'Từ vựng', parent: 'bai28', total_cards: 5 },
  { _id: 'dongtu', title: 'Động từ', parent: 'tuvung', total_cards: 7 },
  { _id: 'khac', title: 'Khác', total_cards: 1 },
];

const badRequest = (message) => (error) => {
  assert.ok(error instanceof ApiError);
  assert.equal(error.status, 400);
  assert.match(error.message, message);
  return true;
};

test('danh sách chỉ gồm bộ ngoài cùng của chính người dùng, kèm tổng của cả cây', async () => {
  const { calls, service } = build({ findOutline: OUTLINE, findPage: [{ _id: 'bai28', title: 'Bài 28' }] });

  assert.deepEqual(await service.listMine({ userId: 'u1', page: 2, limit: 1 }), {
    items: [{ _id: 'bai28', title: 'Bài 28', deck_count: 3, tree_cards: 18 }],
    total: 2,
    page: 2,
    limit: 1,
  });
  assert.deepEqual(calls, [
    ['findOutline', { userId: 'u1' }],
    ['findPage', { ids: ['bai28', 'khac'], skip: 1, limit: 1 }],
  ]);
});

test('bộ có cha đã biến mất vẫn hiện ở ngoài cùng, không mất tích', async () => {
  const { calls, service } = build({ findOutline: [{ _id: 'mocoi', parent: 'da-xoa', total_cards: 2 }], findPage: [] });
  assert.equal((await service.listMine({ userId: 'u1', page: 1, limit: 20 })).total, 1);
  assert.deepEqual(calls[1][1].ids, ['mocoi']);
});

test('chi tiết bộ lồng nhau có đường dẫn, bộ con trực tiếp và tổng số thẻ', async () => {
  const { service } = build({ findVisible: { _id: 'tuvung', user: 'u1', cards: [] }, findOutline: OUTLINE });
  const deck = await service.detail({ userId: 'u1', id: 'tuvung' });

  assert.deepEqual(deck.path, [{ _id: 'bai28', title: 'Bài 28' }]);
  assert.deepEqual(deck.children, [{ ...OUTLINE[3], deck_count: 0, tree_cards: 7 }]);
  assert.deepEqual([deck.deck_count, deck.tree_cards], [1, 12]);
});

test('người khác xem bộ công khai chỉ thấy các bộ con cũng công khai', async () => {
  const { calls, service } = build({ findVisible: { _id: 'bai28', user: 'u1', cards: [] }, findOutline: [OUTLINE[0]] });
  assert.deepEqual((await service.detail({ userId: 'u2', id: 'bai28' })).children, []);
  assert.deepEqual(calls[1], ['findOutline', { userId: 'u1', publicOnly: true }]);
});

test('học một bộ là học cả thẻ của các bộ con, theo thứ tự cây', async () => {
  const card = (front) => ({ front, back: 'x' });
  const { calls, service } = build({
    findVisible: { _id: 'tuvung', user: 'u1', cards: [card('chung')] },
    findOutline: OUTLINE,
    findCards: [{ _id: 'dongtu', cards: [card('行く'), card('来る')] }],
  });

  const deck = await service.studyDeck({ userId: 'u1', id: 'tuvung' });
  assert.deepEqual(deck.cards.map(({ front }) => front), ['chung', '行く', '来る']);
  assert.deepEqual(calls.at(-1), ['findCards', ['dongtu']]);
});

test('tạo bộ con: bộ cha phải của mình, và không quá ba tầng', async () => {
  const results = { findOutline: OUTLINE, create: (doc) => ({ _id: 'moi', ...doc }) };
  const create = (parent) => build(results).service.createDeck({ userId: 'u1', input: { title: 'Mới', parent } });

  assert.equal((await create('tuvung')).parent, 'tuvung');
  await assert.rejects(create('dongtu'), badRequest(/tối đa 3 tầng/));
  await assert.rejects(create('cua-nguoi-khac'), notFound(/bộ thẻ cha/));
});

test('chuyển bộ: chặn vòng và quá tầng, đưa ra ngoài cùng thì luôn được', async () => {
  const move = async (id, parent) => {
    const fake = build({ findOutline: OUTLINE, updateOwned: ({ set }) => ({ _id: id, user: 'u1', ...set }) });
    await fake.service.updateDeck({ userId: 'u1', id, changes: { parent } });
    return fake.calls.find(([name]) => name === 'updateOwned')[1].set;
  };

  assert.deepEqual(await move('khac', 'tuvung'), { parent: 'tuvung' });
  assert.deepEqual(await move('tuvung', 'khac'), { parent: 'khac' });
  assert.deepEqual(await move('dongtu', null), { parent: null });
  await assert.rejects(move('bai28', 'bai28'), badRequest(/chính nó/));
  await assert.rejects(move('bai28', 'dongtu'), badRequest(/bộ con của nó/));
  await assert.rejects(move('tuvung', 'nghe'), badRequest(/tối đa 3 tầng/));
  await assert.rejects(move('khong-co', 'bai28'), notFound(/bộ thẻ/));
});

test('xoá bộ lớn xoá cả mọi bộ con bên trong', async () => {
  const { calls, service } = build({ findOutline: OUTLINE });
  await service.removeDeck({ userId: 'u1', id: 'bai28' });
  assert.deepEqual(calls.at(-1), ['deleteOwned', { ids: ['bai28', 'nghe', 'tuvung', 'dongtu'], userId: 'u1' }]);
});

test('hai bộ lỡ chứa lẫn nhau không làm treo cây', () => {
  const tree = createDeckTree([{ _id: 'a', parent: 'b' }, { _id: 'b', parent: 'a' }]);
  assert.deepEqual(tree.descendants('a').map(({ _id }) => _id), ['b']);
  assert.deepEqual(tree.ancestors('a').map(({ _id }) => _id), ['b']);
});

test('xem bộ thẻ của mình hoặc bộ công khai; bộ riêng của người khác là 404', async () => {
  const { calls, service } = build({ findVisible: DECK });
  assert.deepEqual(await service.detail({ userId: 'u1', id: 'd1' }), { ...DECK, ...ALONE });
  assert.deepEqual(calls[0], ['findVisible', { id: 'd1', userId: 'u1' }]);

  await assert.rejects(build({ findVisible: null }).service.detail({ userId: 'u2', id: 'd1' }), notFound(/bộ thẻ/));
});

test('tạo bộ thẻ gắn với người đang đăng nhập; sửa, xoá chỉ trên bộ của mình', async () => {
  const { calls, service } = build({
    create: (doc) => ({ _id: 'd1', ...doc }),
    updateOwned: ({ set }) => ({ ...DECK, ...set }),
  });

  await service.createDeck({ userId: 'u1', input: { title: 'N5', category: 'custom', is_public: false } });
  assert.equal((await service.updateDeck({ userId: 'u1', id: 'd1', changes: { title: 'N4' } })).title, 'N4');
  await service.removeDeck({ userId: 'u1', id: 'd1' });

  assert.deepEqual(writes(calls), [
    ['create', { title: 'N5', category: 'custom', is_public: false, user: 'u1' }],
    ['updateOwned', { id: 'd1', userId: 'u1', set: { title: 'N4' } }],
    ['deleteOwned', { ids: ['d1'], userId: 'u1' }],
  ]);

  const { service: missing } = build({ updateOwned: null, findOutline: [] });
  await assert.rejects(missing.updateDeck({ userId: 'u2', id: 'd1', changes: { title: 'x' } }), notFound(/bộ thẻ/));
  await assert.rejects(missing.removeDeck({ userId: 'u2', id: 'd1' }), notFound(/bộ thẻ/));
});

test('thêm, sửa, xoá thẻ trả bộ thẻ sau khi đổi', async () => {
  const card = { front: '学生', back: 'học sinh' };
  const updated = { ...DECK, cards: [{ _id: 'c1', ...card }], total_cards: 1 };
  const { calls, service } = build({ pushCard: updated, updateCard: updated, pullCard: DECK });

  assert.deepEqual((await service.addCard({ userId: 'u1', deckId: 'd1', card })).cards, updated.cards);
  assert.deepEqual((await service.updateCard({ userId: 'u1', deckId: 'd1', cardId: 'c1', changes: { back: 'sinh viên' } })).cards, updated.cards);
  assert.deepEqual(await service.removeCard({ userId: 'u1', deckId: 'd1', cardId: 'c1' }), { ...DECK, ...ALONE });

  assert.deepEqual(writes(calls), [
    ['pushCard', { id: 'd1', userId: 'u1', card }],
    ['updateCard', { id: 'd1', userId: 'u1', cardId: 'c1', changes: { back: 'sinh viên' } }],
    ['pullCard', { id: 'd1', userId: 'u1', cardId: 'c1' }],
  ]);
});

test('thẻ không có trong bộ và bộ không phải của mình báo đúng thứ không tìm thấy', async () => {
  const deckExists = build({ updateCard: null, pullCard: null, findOwned: DECK });
  await assert.rejects(
    deckExists.service.updateCard({ userId: 'u1', deckId: 'd1', cardId: 'c9', changes: { back: 'x' } }),
    notFound(/thẻ\./),
  );
  await assert.rejects(deckExists.service.removeCard({ userId: 'u1', deckId: 'd1', cardId: 'c9' }), notFound(/thẻ\./));

  const noDeck = build({ pushCard: null, pullCard: null, findOwned: null });
  await assert.rejects(noDeck.service.addCard({ userId: 'u2', deckId: 'd1', card: { front: 'a', back: 'b' } }), notFound(/bộ thẻ/));
  await assert.rejects(noDeck.service.removeCard({ userId: 'u2', deckId: 'd1', cardId: 'c1' }), notFound(/bộ thẻ/));
});

test('ghi một lượt học trên bộ xem được; bộ riêng của người khác không đếm được', async () => {
  const { calls, service } = build({ countStudy: { _id: 'd1', study_count: 4 } });

  assert.deepEqual(await service.recordStudy({ userId: 'u1', id: 'd1' }), { study_count: 4 });
  assert.deepEqual(calls, [['countStudy', { id: 'd1', userId: 'u1' }]]);

  await assert.rejects(build({ countStudy: null }).service.recordStudy({ userId: 'u2', id: 'd1' }), notFound(/bộ thẻ/));
});
