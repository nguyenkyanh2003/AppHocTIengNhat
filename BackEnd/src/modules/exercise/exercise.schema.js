import { z } from 'zod';

import { paginationQuery } from '../../shared/http/pagination.js';
import { jlptLevel, objectId } from '../../shared/http/schemas.js';

export const idParams = z.object({ id: objectId });

export const levelParams = z.object({ level: jlptLevel });

export const lessonParams = z.object({ lessonID: objectId });

export const resultParams = z.object({ resultId: objectId });

export const historyQuery = paginationQuery;

/**
 * Một câu trả lời ở chế độ Luyện, chấm ngay khi chọn. Hai mã đều là id con
 * trong `questions[]` của bài tập nên phải đúng dạng ObjectId.
 */
export const checkBody = z.object({
  question_id: objectId,
  answer_id: objectId,
});

/**
 * Bài nộp của một lượt làm.
 *
 * `attempt_id` do client sinh khi **bắt đầu** lượt làm và gửi lại đúng ID đó
 * khi thử lại (spec §3.3). Bắt buộc ở đây thay vì tự sinh trên server: chỉ
 * client mới biết hai request là một lượt hay hai lượt khác nhau.
 */
export const submitBody = z.object({
  attempt_id: z.uuid('Lượt làm phải có định danh dạng UUID.'),
  answers: z
    .array(
      z
        .object({
          question_id: z.string().min(1),
          answer_id: z.string().min(1),
        })
        .loose(),
    )
    .min(1, 'Bài làm không được rỗng.'),
  timeSpent: z.coerce.number().int().min(0).optional(),
});
