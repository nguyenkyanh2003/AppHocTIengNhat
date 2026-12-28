import { STREAK_UTC_OFFSET } from './streak-rules.js';

/**
 * Ngày lịch Việt Nam `YYYY-MM-DD` của một cột giờ (cơ sở dữ liệu lưu giờ UTC), để `GROUP BY`
 * chia ngày đúng như streak chia ngày.
 */
export const vietnamDay = (query, column) =>
  query.raw("DATE_FORMAT(CONVERT_TZ(??, '+00:00', ?), '%Y-%m-%d')", [column, STREAK_UTC_OFFSET]);
