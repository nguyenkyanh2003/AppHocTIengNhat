import { z } from 'zod';

import { paginationQuery } from '../../shared/http/pagination.js';
import { recordId, optionalQuery } from '../../shared/http/schemas.js';

/** Khớp các ENUM của bảng `reports` trong `db/schema.sql`. */
export const REPORT_TYPES = ['bug', 'suggestion', 'content', 'other'];
export const REPORT_PRIORITIES = ['low', 'medium', 'high', 'urgent'];
export const REPORT_STATUSES = ['pending', 'in_progress', 'resolved', 'rejected'];

const status = z.enum(REPORT_STATUSES);

export const idParams = z.object({ id: recordId });

/**
 * Trạng thái, phản hồi và thời điểm xử lý do server đặt; trường lạ trong body bị bỏ.
 * Mức ưu tiên cũng vậy: người gửi nào cũng thấy lỗi của mình là "cao", nên quản
 * trị viên đặt nó khi xem báo cáo (mặc định "trung bình" của model).
 */
export const createBody = z.object({
  type: z.enum(REPORT_TYPES),
  title: z.string().trim().min(1, 'Vui lòng nhập tiêu đề.').max(200),
  description: z.string().trim().min(1, 'Vui lòng nhập mô tả.').max(5000),
  related_id: recordId.nullish(),
  related_type: z.string().trim().max(50).nullish(),
});

export const mineQuery = paginationQuery.extend({ status: optionalQuery(status) });

export const adminQuery = paginationQuery.extend({
  status: optionalQuery(status),
  type: optionalQuery(z.enum(REPORT_TYPES)),
  priority: optionalQuery(z.enum(REPORT_PRIORITIES)),
  user_id: optionalQuery(recordId),
});

/** Phản hồi bỏ trống nghĩa là chỉ đổi trạng thái, giữ phản hồi cũ; không gửi mức ưu tiên thì giữ mức cũ. */
export const statusBody = z.object({
  status,
  priority: z.enum(REPORT_PRIORITIES).optional(),
  admin_response: z
    .string()
    .trim()
    .max(5000)
    .optional()
    .transform((value) => value || undefined),
});
