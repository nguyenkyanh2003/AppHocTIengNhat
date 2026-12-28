import { users } from '../src/shared/db/tables.js';
import { readAll, tableStore } from './content-store.js';
import { runScript } from './run-script.js';

/**
 * Nâng quyền admin cho một tài khoản đã đăng ký.
 *
 *   node scripts/make-admin.js <TenDangNhap>
 *
 * POST /api/users/register luôn gán VaiTro 'user', còn endpoint tạo user dành cho admin lại
 * đòi sẵn một admin, nên admin đầu tiên phải được nâng quyền ở đây.
 */
const run = async () => {
  const username = process.argv[2];
  if (!username) throw new Error('Thiếu tên đăng nhập. Dùng: node scripts/make-admin.js <TenDangNhap>');

  const [user] = await readAll(users, { where: { TenDangNhap: username }, fields: ['VaiTro', 'TrangThai'] });
  if (!user) throw new Error(`Không tìm thấy "${username}". Hãy đăng ký tài khoản trong app trước.`);
  if (user.VaiTro === 'admin') {
    console.log(`ℹ️  "${username}" đã là admin, không cần đổi gì.`);
    return;
  }
  await tableStore(users).updateById({ id: user._id, set: { VaiTro: 'admin' } });
  console.log(`✅ Đã nâng "${username}" từ "${user.VaiTro}" lên "admin" (trạng thái: ${user.TrangThai}).`);
};

await runScript(run);
