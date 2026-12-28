import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

import { LINK_TABLES, TABLES } from '../src/shared/db/tables.js';

const schema = readFileSync(new URL('../db/schema.sql', import.meta.url), 'utf8');

/** Tên cột của từng bảng trong `schema.sql`. */
const columnsOf = Object.fromEntries(
  [...schema.matchAll(/CREATE TABLE (\w+) \(\n([\s\S]*?)\n\) DEFAULT/g)].map(([, name, body]) => [
    name,
    [...body.matchAll(/^ {2}`?([a-z_]+)`? +[A-Z]/gm)].map(([, column]) => column),
  ]),
);
const declared = TABLES;

test('mỗi bảng khai báo đúng và đủ cột như lược đồ', () => {
  for (const table of declared) {
    const columns = table.columns().map((column) => column.split('.')[1]);
    assert.deepEqual([...columns].sort(), [...(columnsOf[table.name] ?? [])].sort(), table.name);
  }
});

test('danh sách bảng theo đúng thứ tự lược đồ: bảng cha trước bảng con', () => {
  const inSchema = Object.keys(columnsOf).filter((name) => !LINK_TABLES.includes(name));
  assert.deepEqual(declared.map((table) => table.name), inSchema);
});

test('mọi bảng trong lược đồ đều được khai báo', () => {
  assert.equal(Object.keys(columnsOf).length, 38);
  assert.deepEqual([...declared.map((table) => table.name), ...LINK_TABLES].sort(), Object.keys(columnsOf).sort());
});

test('mọi bảng dùng utf8mb4_bin: collation mặc định coi はし và ハシ là một', () => {
  assert.equal([...schema.matchAll(/COLLATE = utf8mb4_bin;/g)].length, 38);
});
