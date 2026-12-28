import assert from 'node:assert/strict';
import test from 'node:test';

import { LINK_TABLES, TABLES, vocabularies } from '../src/shared/db/tables.js';
import { problemsWriting, schemaColumns, schemaSql } from './schema-rules.js';

test('mỗi bảng khai báo đúng và đủ cột như lược đồ', () => {
  for (const table of TABLES) {
    const columns = table.columns().map((column) => column.split('.')[1]);
    assert.deepEqual([...columns].sort(), Object.keys(schemaColumns[table.name] ?? {}).sort(), table.name);
  }
});

test('danh sách bảng theo đúng thứ tự lược đồ: bảng cha trước bảng con', () => {
  const inSchema = Object.keys(schemaColumns).filter((name) => !LINK_TABLES.includes(name));
  assert.deepEqual(TABLES.map((table) => table.name), inSchema);
});

test('mọi bảng trong lược đồ đều được khai báo', () => {
  assert.equal(Object.keys(schemaColumns).length, 38);
  assert.deepEqual([...TABLES.map((table) => table.name), ...LINK_TABLES].sort(), Object.keys(schemaColumns).sort());
});

test('mọi bảng dùng utf8mb4_bin: collation mặc định coi はし và ハシ là một', () => {
  assert.equal([...schemaSql.matchAll(/COLLATE = utf8mb4_bin;/g)].length, 38);
});

test('CHECK không nhắc cột khoá ngoại: MySQL nhận nhưng TiDB từ chối tạo bảng (lỗi 3823)', () => {
  const tables = [...schemaSql.matchAll(/CREATE TABLE (\w+) \(\n([\s\S]*?)\n\) DEFAULT/g)];
  const checks = tables.flatMap(([, table, body]) => {
    const foreign = [...body.matchAll(/FOREIGN KEY \((\w+)\)/g)].map(([, column]) => column);
    return [...body.matchAll(/CONSTRAINT (\w+) CHECK \(([\s\S]*?)\)(?=,?\n {2}(?:CONSTRAINT|\w)|$)/g)]
      .map(([, name, rule]) => [`${table}.${name}`, foreign.filter((column) => new RegExp(`\\b${column}\\b`).test(rule))]);
  });
  assert.equal(checks.length, [...schemaSql.matchAll(/ CHECK \(/g)].length);
  assert.deepEqual(checks.filter(([, columns]) => columns.length > 0), []);
});

test('xoá tài khoản xoá theo mọi dữ liệu của người đó; thông báo họ gửi cho người khác chỉ mất tên', () => {
  const rules = [...schemaSql.matchAll(/CONSTRAINT (\w+) FOREIGN KEY \((\w+)\) REFERENCES users \(id\) ON DELETE ([A-Z ]+?)(?:,|\n)/g)];
  assert.equal(rules.length, [...schemaSql.matchAll(/REFERENCES users/g)].length);
  assert.deepEqual(rules.filter(([, , , action]) => action !== 'CASCADE').map(([, , column, action]) => [column, action]), [
    ['sender_id', 'SET NULL'],
  ]);
});

test('bộ kiểm của test bắt đúng lỗi mà MySQL sẽ báo', () => {
  assert.deepEqual(problemsWriting(vocabularies, { word: '水', hiragana: 'みず', meaning: 'nước', level: 'N5' }), []);
  assert.deepEqual(problemsWriting(vocabularies, { word: 'x'.repeat(1000), hiragana: null, level: 'N9' }), [
    'thiếu hiragana', 'thiếu meaning', `word dài quá ${schemaColumns.vocabularies.word.size} ký tự`, 'hiragana không được trống', 'level = "N9" không có trong ENUM',
  ]);
});
