import { randomInt } from 'node:crypto';

const MAX_BASE_LENGTH = 20;
const MIN_LENGTH = 3;
const FALLBACK = 'hocvien';
const ATTEMPTS = 10;

/**
 * Phần gốc của tên đăng nhập: họ tên bỏ dấu, viết liền. Không lấy từ email, vì bảng
 * xếp hạng hiện tên đăng nhập cho mọi người học. Tên không có chữ Latinh (tiếng Nhật,
 * tiếng Nga…) dùng tên chung.
 */
export const usernameBase = (name) => {
  const latin = name
    .replace(/[đĐ]/g, 'd')
    .normalize('NFD')
    .toLowerCase()
    .replace(/[^a-z0-9]/g, '')
    .slice(0, MAX_BASE_LENGTH);
  return latin.length >= MIN_LENGTH ? latin : FALLBACK;
};

/** Tên chưa có người dùng, thêm bốn chữ số khi trùng. `isTaken(tên)` hỏi kho dữ liệu. */
export const pickUsername = async ({ name, isTaken, random = () => randomInt(1000, 10_000) }) => {
  const base = usernameBase(name);
  if (!(await isTaken(base))) return base;
  for (let attempt = 0; attempt < ATTEMPTS; attempt += 1) {
    const candidate = `${base}${random()}`;
    if (!(await isTaken(candidate))) return candidate;
  }
  return `${base}${Date.now()}`;
};
