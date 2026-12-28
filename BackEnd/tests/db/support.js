import { after, before, beforeEach } from 'node:test';

import env from '../../src/config/env.js';
import { database } from '../../src/shared/db/database.js';
import { loadSchema } from '../../src/shared/db/load-schema.js';

if (!env.mysql.database?.endsWith('_test')) {
  throw new Error(`Test này xoá sạch mọi bảng nên chỉ chạy trên cơ sở dữ liệu có tên kết thúc "_test", không phải "${env.mysql.database}".`);
}

const db = () => database.on();
const tableNames = async () => (await db()('information_schema.tables')
  .where({ table_schema: env.mysql.database })
  .select({ name: 'table_name' })).map((row) => row.name);

const withoutForeignKeys = (work) => db().transaction(async (trx) => {
  await trx.raw('SET FOREIGN_KEY_CHECKS = 0');
  await work(trx);
  await trx.raw('SET FOREIGN_KEY_CHECKS = 1');
});

/** Dựng lại bảng trước cả tệp, xoá sạch dữ liệu trước từng test. */
export const useDatabase = () => {
  before(async () => {
    const names = await tableNames();
    await withoutForeignKeys(async (trx) => {
      for (const name of names) await trx.raw('DROP TABLE ??', [name]);
    });
    await loadSchema(db());
  });
  beforeEach(async () => {
    const names = await tableNames();
    await withoutForeignKeys(async (trx) => {
      for (const name of names) await trx(name).delete();
    });
  });
  after(() => database.close());
  return db;
};

/** Thêm một bản ghi theo tên trường của API, trả về đúng bản ghi đọc lại. */
export const insert = async (table, doc) => {
  const row = table.newRow(doc);
  await db()(table.name).insert(row);
  return table.fromRow(await db()(table.name).where({ id: row.id }).first());
};
