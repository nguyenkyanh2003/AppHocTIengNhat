/**
 * Chuyển toàn bộ dữ liệu từ MongoDB cũ sang MySQL. **Chỉ đọc** ở phía MongoDB.
 *
 *   node scripts/migrate-from-mongo.js            # đếm thử, không ghi gì
 *   node scripts/migrate-from-mongo.js --write    # ghi vào MySQL còn trống
 *   node scripts/migrate-from-mongo.js --write --replace   # xoá sạch bảng rồi ghi lại
 *
 * Cần `MONGODB_URI`, `DB_NAME` và các biến `MYSQL_*` trong `.env`. Mọi dòng ghi trong một
 * giao dịch: hỏng giữa chừng thì MySQL như chưa có gì.
 */
import { MongoClient } from 'mongodb';

import env from '../src/config/env.js';
import { database } from '../src/shared/db/database.js';
import { COLLECTIONS, convert } from './mongo-to-mysql.js';

const BATCH = 250;
const write = process.argv.includes('--write');
const replace = process.argv.includes('--replace');

const readMongo = async () => {
  const client = await MongoClient.connect(process.env.MONGODB_URI, { readPreference: 'primary' });
  try {
    const db = client.db(process.env.DB_NAME || 'AppHocTiengNhat');
    const lists = await Promise.all(COLLECTIONS.map((name) => db.collection(name).find().sort({ _id: 1 }).toArray()));
    return Object.fromEntries(COLLECTIONS.map((name, index) => [name, lists[index]]));
  } finally {
    await client.close();
  }
};

const countOf = async (db, table) => Number((await db(table).count({ n: '*' }))[0].n);

const main = async () => {
  if (!process.env.MONGODB_URI) throw new Error('Thiếu MONGODB_URI trong .env.');
  const { rows, skipped } = convert(await readMongo());
  const names = [...rows.keys()];

  const reasons = Map.groupBy(skipped, (line) => line.split(': ').at(-1));
  for (const [reason, lines] of reasons) console.log(`⚠️  Bỏ ${lines.length}: ${reason}`);
  if (!write) {
    for (const [name, list] of rows) console.log(`${name.padEnd(26)}${list.length}`);
    console.log('Chỉ đếm thử. Thêm --write để ghi vào MySQL.');
    return;
  }

  const db = database.on();
  const session = await database.begin();
  try {
    for (const name of [...names].reverse()) {
      if (await countOf(session, name) === 0) continue;
      if (!replace) throw new Error(`Bảng ${name} đã có dữ liệu. Thêm --replace nếu thật sự muốn xoá và ghi lại.`);
      await session(name).delete();
    }
    for (const [name, list] of rows) {
      for (let at = 0; at < list.length; at += BATCH) await session(name).insert(list.slice(at, at + BATCH));
    }
    await session.commit();
  } catch (error) {
    await session.rollback().catch(() => {});
    throw error;
  }

  let wrong = 0;
  for (const [name, list] of rows) {
    const saved = await countOf(db, name);
    if (saved !== list.length) wrong += 1;
    console.log(`${saved === list.length ? '✅' : '❌'} ${name.padEnd(26)}${saved}/${list.length}`);
  }
  if (wrong > 0) throw new Error(`${wrong} bảng không đủ dòng.`);
  console.log(`Đã chuyển xong vào cơ sở dữ liệu "${env.mysql.database}".`);
};

try {
  await main();
} catch (error) {
  console.error('❌', error.sqlMessage ?? error.message);
  process.exitCode = 1;
} finally {
  await database.close();
}
