import assert from 'node:assert/strict';
import test from 'node:test';

import knex from 'knex';

import { bool, defineTable, json, jsonList, likePattern, optional } from '../src/shared/db/define-table.js';

const words = defineTable('words', {
  Tu: 'word',
  lesson: optional('lesson_id'),
  note: 'note',
  hidden: bool('is_hidden'),
  tags: jsonList('tags'),
  extra: optional(json('extra')),
});

const sql = knex({ client: 'mysql2' });
const NOW = new Date('2026-12-28T00:00:00.000Z');

test('hỏi một trường không khai báo thì ném lỗi, không im lặng trả rỗng', () => {
  assert.throws(() => words.column('VaiTro'), /words không có trường "VaiTro"/);
  assert.throws(() => sql('words').where(words.matching({ VaiTro: 1 })).toString(), RangeError);
  assert.throws(() => words.toRow({ VaiTro: 1 }), RangeError);
});

test('đọc một dòng: đổi tên cột, 0/1 thành đúng/sai, bỏ trường tuỳ chọn đang trống', () => {
  const row = { id: 'a', word: '水', lesson_id: null, note: null, is_hidden: 1, tags: ['n5'], extra: null };
  assert.deepEqual(words.fromRow(row), { _id: 'a', Tu: '水', note: null, hidden: true, tags: ['n5'] });
  assert.equal(words.fromRow(undefined), null);
});

test('dòng mới có mã, giờ tạo và giá trị mặc định của cột JSON', () => {
  const row = words.newRow({ Tu: '水', note: undefined }, NOW);
  assert.match(row.id, /^[0-9a-f]{24}$/);
  assert.deepEqual({ ...row, id: null }, { id: null, word: '水', tags: '[]', created_at: NOW, updated_at: NOW });
});

test('sửa thì chỉ ghi trường được truyền, kèm giờ sửa', () => {
  assert.deepEqual(words.changes({ tags: ['a'], note: null, Tu: undefined }, NOW), { tags: '["a"]', note: null, updated_at: NOW });
});

test('bộ lọc: bằng, một trong, đang trống, và bỏ qua undefined', () => {
  const query = sql('words').where(words.matching({ Tu: '水', note: ['a', 'b'], lesson: null, hidden: undefined }));
  assert.equal(query.toString(), "select * from `words` where (`words`.`word` = '水' and `words`.`note` in ('a', 'b') and `words`.`lesson_id` is null)");
  assert.match(sql('words').where(words.matching({ note: [] })).toString(), /1 = 0/);
});

test('ký tự đại diện người dùng gõ là chữ thường', () => {
  assert.equal(likePattern('50%_a\\'), '%50\\%\\_a\\\\%');
});
