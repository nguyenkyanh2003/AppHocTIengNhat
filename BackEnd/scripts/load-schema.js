/** Tạo 38 bảng trong cơ sở dữ liệu còn trống của `MYSQL_DATABASE`: `npm run db:schema`. */
import env from '../src/config/env.js';
import { database } from '../src/shared/db/database.js';
import { loadSchema } from '../src/shared/db/load-schema.js';

try {
  const db = database.on();
  const [[{ version }]] = await db.raw('SELECT VERSION() AS version');
  if (version.includes('TiDB')) {
    // TiDB mặc định bỏ qua CHECK. Tắt mà cứ tạo bảng thì thẻ ôn sai loại vẫn ghi được.
    const [[{ enabled }]] = await db.raw('SELECT @@GLOBAL.tidb_enable_check_constraint AS enabled');
    if (Number(enabled) !== 1) throw new Error('Chạy "SET GLOBAL tidb_enable_check_constraint = ON" trong SQL Editor của TiDB trước.');
  }
  await loadSchema(db);
  console.log(`✅ Đã tạo bảng trong "${env.mysql.database}".`);
} catch (error) {
  console.error('❌', error.sqlMessage ?? error.message);
  process.exitCode = 1;
} finally {
  await database.close();
}
