import env from '../src/config/env.js';
import { database } from '../src/shared/db/database.js';

/**
 * Chạy phần chính của một script trên cơ sở dữ liệu trong `.env`: nói rõ đang ghi vào đâu,
 * in lỗi gọn, luôn đóng kết nối. [main] trả `false` thì script kết thúc với mã lỗi.
 */
export const runScript = async (main) => {
  try {
    console.log(`🗄️  Cơ sở dữ liệu "${env.mysql.database}"`);
    if ((await main()) === false) process.exitCode = 1;
  } catch (error) {
    console.error('❌', error.sqlMessage ?? error.message);
    process.exitCode = 1;
  } finally {
    await database.close();
  }
};
