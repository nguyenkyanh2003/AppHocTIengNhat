import { database } from './database.js';

/**
 * Gom nhiều lệnh ghi (vd. lịch ôn tập + hoạt động học) vào một giao dịch MySQL, để
 * service không phải tự mở, chốt hay huỷ.
 *
 * Có hai kiểu lỗi, **không được lẫn lộn** vì cách xử lý ngược nhau:
 *
 * - Hai giao dịch giẫm chân nhau (deadlock, chờ khoá quá lâu, xung đột ghi của TiDB):
 *   giao dịch này đã bị huỷ, chưa ghi gì, nên chạy lại từ đầu là an toàn.
 * - Mất kết nối đúng lúc `COMMIT`: không biết máy chủ đã ghi hay chưa. Chạy lại có thể
 *   ghi hai lần, nên báo lỗi ra ngoài. App gửi lại yêu cầu, và khoá duy nhất
 *   `(user_id, event_key)` nhận ra lượt đã ghi.
 */
const RETRYABLE = new Set([
  1213, // deadlock
  1205, // chờ khoá quá lâu
  9007, // TiDB: xung đột ghi
  8022, // TiDB: commit bị từ chối, chưa ghi gì
  8028, // TiDB: lược đồ vừa đổi
]);

/**
 * Lỗi mà repository muốn giao dịch chạy lại từ đầu, vd. khoá hoạt động vừa bị một giao
 * dịch khác ghi trước: lần chạy lại sẽ đọc thấy nó và đi nhánh trùng.
 */
export class RetryTransaction extends Error {}

const isRetryable = (error) => error instanceof RetryTransaction || RETRYABLE.has(error?.errno);

/** Huỷ mà không để lỗi của chính lệnh huỷ che mất lỗi gốc. MySQL tự huỷ khi kết nối đứt. */
const rollbackQuietly = async (session) => {
  try {
    await session.rollback();
  } catch {
    // Cố ý bỏ qua: xem giải thích ở trên.
  }
};

/**
 * Chờ một chút trước khi chạy lại, dài dần và có phần ngẫu nhiên: hai giao dịch vừa giẫm
 * chân nhau mà cùng chạy lại ngay thì lại giẫm tiếp, hết lượt trong vài mili giây.
 */
const waitBeforeRetry = (attempt) => {
  const ceiling = 50 * 2 ** (attempt - 1);
  const delay = ceiling / 2 + Math.random() * (ceiling / 2);
  return new Promise((resolve) => {
    setTimeout(resolve, delay);
  });
};

/** [begin] mở một giao dịch có `commit()` và `rollback()`; test truyền bản giả. */
export const createUnitOfWork = ({ begin, maxRetries = 5, backoff = waitBeforeRetry }) => ({
  async run(fn) {
    for (let attempt = 1; ; attempt += 1) {
      const session = await begin();
      try {
        const result = await fn({ session });
        await session.commit();
        return result;
      } catch (error) {
        await rollbackQuietly(session);
        if (!isRetryable(error) || attempt >= maxRetries) throw error;
        await backoff(attempt);
      }
    }
  },
});

export const unitOfWork = createUnitOfWork({ begin: () => database.begin() });

export default unitOfWork;
