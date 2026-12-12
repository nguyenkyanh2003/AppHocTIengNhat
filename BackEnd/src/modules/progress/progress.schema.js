import { z } from 'zod';

import { jlptLevel, optionalQuery } from '../../shared/http/schemas.js';

/** Kỳ của biểu đồ học tập — đúng ba lựa chọn màn dashboard đang gửi. */
export const timelineQuery = z.object({
  period: z.enum(['week', 'month', 'year']).default('week'),
});

/** Bỏ trống `year` thì service lấy năm hiện tại theo giờ Việt Nam. */
export const heatmapQuery = z.object({
  year: optionalQuery(z.coerce.number().int().min(2000).max(2100)),
});

/**
 * Trang chủ: `level` là trình độ trong hồ sơ (khi chưa học bài nào), `word_level`
 * là trình độ của "từ mới hôm nay", `day` là số thứ tự ngày theo lịch của máy
 * người học — để từ đổi đúng nửa đêm giờ địa phương, không theo giờ server.
 */
export const homeTodayQuery = z.object({
  level: jlptLevel,
  word_level: jlptLevel,
  day: z.coerce.number().int().min(0).max(1_000_000),
});

export const analyticsQuery = z.object({
  period: z.enum(['7d', '30d', '90d']).default('7d'),
});
