import { z } from 'zod';

import { optionalQuery } from '../../shared/http/schemas.js';
import { BOOK_KEYS, UNIT_ID_PATTERN } from './listening-content.js';

/** `x05-1`: quyển, số bài, số hoạt động — xem `unitIdOf`. */
const trackId = z.string().regex(UNIT_ID_PATTERN, 'Mã bài nghe không hợp lệ.');

export const trackParams = z.object({ trackId });

export const listQuery = z.object({
  book: optionalQuery(z.enum(BOOK_KEYS)),
  topic: optionalQuery(z.coerce.number().int().min(1).max(9)),
});

/**
 * Bài nộp của một lượt nghe: `seed` của lượt (server sinh lại đúng bộ câu
 * hỏi để chấm) và lựa chọn từng câu. `attempt_id` như bài tập: client sinh
 * khi bắt đầu và gửi lại đúng ID đó khi thử lại.
 */
export const submitBody = z.object({
  attempt_id: z.uuid('Lượt làm phải có định danh dạng UUID.'),
  seed: z.coerce.number().int().min(1).max(2 ** 31 - 1),
  answers: z
    .array(z.object({ question_id: z.string().min(1).max(10), choice: z.number().int().min(0).max(3) }))
    .min(1, 'Bài làm không được rỗng.')
    .max(20),
});
