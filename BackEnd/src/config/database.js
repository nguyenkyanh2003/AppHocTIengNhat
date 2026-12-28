import { database } from '../shared/db/database.js';
import env from './env.js';

/** Thử một câu truy vấn để sai địa chỉ hay mật khẩu thì server dừng ngay lúc khởi động. */
export const connectDatabase = async () => {
  await database.on().raw('SELECT 1');
  console.log(`✅ Kết nối MySQL, cơ sở dữ liệu '${env.mysql.database}', thành công!`);
};

export const disconnectDatabase = () => database.close();
