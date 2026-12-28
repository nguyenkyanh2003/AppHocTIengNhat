import { z } from 'zod';

/**
 * Schema zod dùng chung giữa các module.
 *
 * Một schema chỉ chuyển về đây khi đã xuất hiện ở module thứ hai — để cùng một
 * loại dữ liệu sai luôn nhận cùng một câu báo lỗi, dù gọi endpoint nào.
 */

/** Mã bản ghi: 24 ký tự hex. Viết hoa vẫn nhận, nhưng database so chữ đúng từng ký tự nên đổi về thường. */
export const objectId = z.string().regex(/^[a-f0-9]{24}$/i, 'Định danh không hợp lệ.').toLowerCase();

/** Cấp độ JLPT, khớp ENUM `level` của các bảng nội dung. */
export const JLPT_LEVELS = Object.freeze(['N5', 'N4', 'N3', 'N2', 'N1']);

export const jlptLevel = z.enum(JLPT_LEVELS);

/** Bài học của một nội dung: ô bỏ trống nghĩa là không gắn bài nào. */
export const lessonRef = z.preprocess((value) => (value === '' ? null : value), objectId.nullable());

/**
 * Tham số query không bắt buộc. Ô bỏ trống (`?level=`) được coi như không
 * truyền, vì form và bộ lọc phía client thường gửi chuỗi rỗng cho "tất cả".
 */
export const optionalQuery = (schema) =>
  z.preprocess((value) => (value === '' || value === null ? undefined : value), schema.optional());
