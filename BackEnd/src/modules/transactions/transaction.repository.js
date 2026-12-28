import { database } from '../../shared/db/database.js';
import { transactions, users } from '../../shared/db/tables.js';

/** Người giao dịch hiện trên màn quản trị. */
const USER_FIELDS = ['HoTen', 'Email', 'TenDangNhap'];
const NEWEST_FIRST = [
  { column: transactions.column('createdAt'), order: 'desc' },
  { column: transactions.column('_id'), order: 'desc' },
];

const readWithUser = (row) => ({ ...transactions.fromRow(row), user: users.refFrom(row, 'user') });

/** [createdFrom] và [createdTo] là khoảng thời gian tạo, tính cả hai đầu. */
const matching = ({ createdFrom, createdTo, ...filter }) => (query) => {
  query.where(transactions.matching(filter));
  if (createdFrom) query.where(transactions.column('createdAt'), '>=', createdFrom);
  if (createdTo) query.where(transactions.column('createdAt'), '<=', createdTo);
};

/** Mọi truy vấn MySQL của giao dịch thanh toán. */
export const createTransactionRepository = ({ db = database } = {}) => {
  const rowsOf = () => db.on()(transactions.name);
  /** `user` là người giao dịch ({ _id, HoTen, Email, TenDangNhap }) thay vì mã. */
  const withUser = () => rowsOf()
    .join(users.name, users.column('_id'), transactions.column('user'))
    .select([...transactions.columns(), ...users.refColumns('user', USER_FIELDS)]);

  const countAll = async (filter = {}) => {
    const [{ total }] = await rowsOf().where(matching(filter)).count({ total: '*' });
    return total;
  };

  return {
    async create(doc) {
      const row = transactions.newRow(doc);
      await rowsOf().insert(row);
      return transactions.fromRow(await rowsOf().where({ id: row.id }).first());
    },

    async findPage({ filter, skip, limit }) {
      const rows = await withUser().where(matching(filter)).orderBy(NEWEST_FIRST).offset(skip).limit(limit);
      return rows.map(readWithUser);
    },

    count: countAll,

    /** Chỉ ghi khi giao dịch còn ở một trong các trạng thái `from`; `null` khi không còn. */
    async updateStatus({ id, from, set }) {
      const changed = await rowsOf().where({ id }).whereIn('status', from).update(transactions.changes(set));
      return changed ? readWithUser(await withUser().where(transactions.matching({ _id: id })).first()) : null;
    },

    async exists(id) {
      return Boolean(await rowsOf().where({ id }).first('id'));
    },

    /** `revenue` chỉ cộng giao dịch VND đã hoàn thành: xu và đá quý không phải tiền thu. */
    async stats() {
      const [total, byStatus, [{ amount }]] = await Promise.all([
        countAll(),
        rowsOf().select({ _id: 'status' }).count({ count: '*' }).groupBy('status').orderByRaw('CAST(status AS CHAR)'),
        rowsOf().where({ status: 'completed', currency: 'VND' }).sum({ amount: 'amount' }),
      ]);
      return { total, byStatus, revenue: amount ?? 0 };
    },
  };
};

export const transactionRepository = createTransactionRepository();
