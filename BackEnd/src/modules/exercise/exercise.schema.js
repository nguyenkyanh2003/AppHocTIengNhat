import { z } from 'zod';

import { paginationQuery } from '../../shared/http/pagination.js';
import { jlptLevel, objectId, optionalQuery } from '../../shared/http/schemas.js';

export const idParams = z.object({ id: objectId });

export const levelParams = z.object({ level: jlptLevel });

export const lessonParams = z.object({ lessonID: objectId });

export const resultParams = z.object({ resultId: objectId });

export const historyQuery = paginationQuery;

/** Khớp ENUM và giới hạn cột trong `db/schema.sql`. */
export const EXERCISE_TYPES = ['Từ vựng', 'Ngữ pháp', 'Kanji', 'Tổng hợp'];

const required = (label) => z.string().trim().min(1, `Vui lòng nhập ${label}.`);

export const adminQuery = paginationQuery.extend({
  level: optionalQuery(jlptLevel),
  type: optionalQuery(z.enum(EXERCISE_TYPES)),
  lesson: optionalQuery(objectId),
  status: optionalQuery(z.enum(['active', 'hidden'])),
  search: optionalQuery(z.string().trim().min(1).max(100)),
});

/**
 * `_id` của câu hỏi và đáp án gửi lại khi sửa thì được giữ: kết quả đã nộp trỏ tới
 * chúng, đổi `_id` là người học xem lại bài cũ không còn thấy câu mình đã chọn.
 */
const answerBody = z.object({
  _id: objectId.optional(),
  content: required('nội dung đáp án').max(500),
  is_correct: z.boolean(),
});

const questionBody = z.object({
  _id: objectId.optional(),
  content: required('nội dung câu hỏi').max(2000),
  explanation: z.string().trim().max(2000).optional(),
  answers: z
    .array(answerBody)
    .min(2, 'Câu hỏi cần ít nhất 2 đáp án.')
    .max(4, 'Câu hỏi có nhiều nhất 4 đáp án.')
    .refine((answers) => answers.filter((answer) => answer.is_correct).length === 1, 'Câu hỏi cần đúng một đáp án đúng.')
    .refine(
      (answers) => new Set(answers.map((answer) => answer.content)).size === answers.length,
      'Câu hỏi có hai đáp án giống nhau.',
    ),
});

const exerciseFields = {
  lesson_id: objectId,
  title: required('tên bài tập').max(200),
  type: z.enum(EXERCISE_TYPES),
  level: jlptLevel,
  description: z.string().trim().max(1000),
  questions: z.array(questionBody).min(1, 'Bài tập cần ít nhất một câu hỏi.').max(100, 'Bài tập có nhiều nhất 100 câu hỏi.'),
  time_limit: z.number().int().min(0).max(300),
  pass_score: z.number().int().min(0).max(100),
  is_active: z.boolean(),
};

export const createBody = z.object({
  ...exerciseFields,
  description: exerciseFields.description.optional(),
  time_limit: exerciseFields.time_limit.default(0),
  pass_score: exerciseFields.pass_score.default(60),
  is_active: exerciseFields.is_active.default(true),
});

/** Sửa chỉ ghi trường được gửi, nên không có `.default()` ở đây. */
export const updateBody = z
  .object(exerciseFields)
  .partial()
  .refine((changes) => Object.keys(changes).length > 0, 'Không có gì để cập nhật.');

/**
 * Một câu trả lời ở chế độ Luyện, chấm ngay khi chọn. Hai mã đều là id con
 * trong `questions[]` của bài tập nên phải đúng dạng mã 24 ký tự hex.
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
