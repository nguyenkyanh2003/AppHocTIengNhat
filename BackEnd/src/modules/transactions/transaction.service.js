import { isDuplicateKeyError } from '../../shared/db/duplicate-key.js';
import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { withoutUndefined } from '../../shared/utils/object.js';
import { transactionRepository } from './transaction.repository.js';

/** Khoảng ngày theo `createdAt`; không truyền đầu nào thì không lọc theo ngày. */
const createdBetween = (startDate, endDate) =>
  startDate || endDate ? withoutUndefined({ $gte: startDate, $lte: endDate }) : undefined;

/**
 * Trạng thái mà từ đó được chuyển sang từng trạng thái đích. Giao dịch đã thất bại,
 * huỷ hay hoàn tiền là kết thúc: không quay lại "hoàn thành" được.
 */
const REACHABLE_FROM = Object.freeze({
  pending: [],
  processing: ['pending'],
  completed: ['pending', 'processing'],
  failed: ['pending', 'processing'],
  cancelled: ['pending', 'processing'],
  refunded: ['completed'],
});

/**
 * Bản đồ án chưa nối cổng thanh toán: người dùng chỉ gửi yêu cầu, quản trị viên
 * đối soát rồi đổi trạng thái bằng tay.
 */
export const createTransactionService = ({ repository }) => ({
  async create({ userId, input }) {
    try {
      return await repository.create({ ...input, user: userId, status: 'pending' });
    } catch (error) {
      if (isDuplicateKeyError(error)) {
        throw ApiError.conflict('Mã thanh toán này đã gắn với một giao dịch khác.', { code: 'DUPLICATE_PAYMENT_REF' });
      }
      throw error;
    }
  },

  async listAll({ page, limit, status, type, userId, startDate, endDate }) {
    const filter = withoutUndefined({ status, type, user: userId, createdAt: createdBetween(startDate, endDate) });
    const [items, total] = await Promise.all([
      repository.findPage({ filter, skip: toSkip({ page, limit }), limit }),
      repository.count(filter),
    ]);
    return { items, total, page, limit };
  },

  /**
   * Điều kiện trạng thái nằm ngay trong lệnh ghi: hai quản trị viên cùng mở một
   * giao dịch, người bấm sau nhận 409 thay vì ghi đè kết quả người trước vừa duyệt.
   */
  async updateStatus({ id, status, notes }) {
    const transaction = await repository.updateStatus({
      id,
      from: REACHABLE_FROM[status],
      set: withoutUndefined({ status, notes }),
    });
    if (transaction) return transaction;
    if (!(await repository.exists(id))) throw ApiError.notFound('Không tìm thấy giao dịch.');
    throw ApiError.conflict('Giao dịch đã được xử lý trước đó. Tải lại để xem trạng thái mới.', {
      code: 'TRANSACTION_STATUS_CONFLICT',
    });
  },

  /** Số giao dịch theo trạng thái và tổng tiền đã thu, trên toàn hệ thống. */
  stats() {
    return repository.stats();
  },
});

export const transactionService = createTransactionService({ repository: transactionRepository });
