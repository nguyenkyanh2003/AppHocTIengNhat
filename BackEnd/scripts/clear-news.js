import { database } from '../src/shared/db/database.js';
import { runScript } from './run-script.js';

/** Xoá mọi bài đọc, để nạp lại bằng `seed-news.js`. */
await runScript(async () => {
  const removed = await database.on()('news').delete();
  console.log(`🗑️  Đã xoá ${removed} bài đọc.`);
});
