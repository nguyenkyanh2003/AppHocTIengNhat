import { z } from 'zod';

/**
 * Nhận thưởng không mang dữ liệu nào: ngày và số XP do server quyết. Chặn
 * body lạ để client không tưởng rằng mình gửi được số XP hay ngày khác.
 * `optional`: Express 5 để `req.body` là `undefined` khi request không có body.
 */
export const claimBody = z.object({}).strict().optional();
