import Transaction from '../../../model/Transaction.js';

/** Người giao dịch hiện trên màn quản trị (tên field tiếng Việt của model `User`). */
const USER_FIELDS = 'HoTen Email TenDangNhap';
const NEWEST_FIRST = { createdAt: -1, _id: -1 };

/** Mọi truy vấn Mongoose của giao dịch. */
export const createTransactionRepository = ({ Transaction: model }) => ({
  async create(doc) {
    return (await model.create(doc)).toObject();
  },

  findPage({ filter, skip, limit }) {
    return model.find(filter).populate('user', USER_FIELDS).sort(NEWEST_FIRST).skip(skip).limit(limit).lean();
  },

  count(filter) {
    return model.countDocuments(filter);
  },

  /** Chỉ ghi khi giao dịch còn ở một trong các trạng thái `from`; `null` khi không còn. */
  updateStatus({ id, from, set }) {
    return model
      .findOneAndUpdate({ _id: id, status: { $in: from } }, { $set: set }, { returnDocument: 'after', runValidators: true })
      .populate('user', USER_FIELDS)
      .lean();
  },

  exists(id) {
    return model.exists({ _id: id });
  },

  /** `revenue` chỉ cộng giao dịch VND đã hoàn thành: xu và đá quý không phải tiền thu. */
  async stats() {
    const [total, byStatus, revenue] = await Promise.all([
      model.countDocuments(),
      model.aggregate([{ $group: { _id: '$status', count: { $sum: 1 } } }]),
      model.aggregate([
        { $match: { status: 'completed', currency: 'VND' } },
        { $group: { _id: null, amount: { $sum: '$amount' } } },
      ]),
    ]);
    return { total, byStatus, revenue: revenue[0]?.amount ?? 0 };
  },
});

export const transactionRepository = createTransactionRepository({ Transaction });
