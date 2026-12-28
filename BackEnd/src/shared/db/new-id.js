import { randomBytes } from 'node:crypto';

/**
 * Mã bản ghi: 24 ký tự hex, bốn byte đầu là giây tạo, rồi năm byte riêng của tiến
 * trình và một bộ đếm ba byte.
 *
 * Cùng dạng với mã đã có từ trước, nên `objectId` trong `schemas.js`, phiên đăng nhập
 * và app đang cài không phải đổi. Mã tăng dần theo thời gian: sắp theo `id` cũng là
 * sắp theo lúc tạo.
 */
const PROCESS_PART = randomBytes(5).toString('hex');
let counter = randomBytes(3).readUIntBE(0, 3);

export const newId = (at = Date.now()) => {
  counter = (counter + 1) % 0x1000000;
  const seconds = Math.floor(at / 1000).toString(16).padStart(8, '0');
  return seconds + PROCESS_PART + counter.toString(16).padStart(6, '0');
};
