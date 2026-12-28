import { database } from '../../shared/db/database.js';
import { reports, users } from '../../shared/db/tables.js';

/** Người gửi hiện trên màn quản trị. */
const USER_FIELDS = ['HoTen', 'Email', 'TenDangNhap'];
const NEWEST_FIRST = [
  { column: reports.column('createdAt'), order: 'desc' },
  { column: reports.column('_id'), order: 'desc' },
];

const readWithUser = (row) => ({ ...reports.fromRow(row), user_id: users.refFrom(row, 'user') });

/** Mọi truy vấn MySQL của báo cáo. */
export const createReportRepository = ({ db = database } = {}) => {
  const rowsOf = () => db.on()(reports.name);
  /** `user_id` là người gửi ({ _id, HoTen, Email, TenDangNhap }) thay vì mã. */
  const withUser = () => rowsOf()
    .join(users.name, users.column('_id'), reports.column('user_id'))
    .select([...reports.columns(), ...users.refColumns('user', USER_FIELDS)]);

  const countAll = async (filter = {}) => {
    const [{ total }] = await rowsOf().where(reports.matching(filter)).count({ total: '*' });
    return total;
  };
  const countBy = (field) => rowsOf().select({ _id: field }).count({ count: '*' }).groupBy(field).orderByRaw('CAST(?? AS CHAR)', [field]);
  const findById = async (id) => reports.fromRow(await rowsOf().where({ id }).first());

  return {
    async create(doc) {
      const row = reports.newRow(doc);
      await rowsOf().insert(row);
      return findById(row.id);
    },

    async findPage({ filter, skip, limit, withUser: includeUser }) {
      const query = includeUser ? withUser() : rowsOf();
      const rows = await query.where(reports.matching(filter)).orderBy(NEWEST_FIRST).offset(skip).limit(limit);
      return rows.map(includeUser ? readWithUser : reports.fromRow);
    },

    count: countAll,
    findById,

    /** `null` khi báo cáo đã bị xoá. */
    async updateStatus({ id, set }) {
      await rowsOf().where({ id }).update(reports.changes(set));
      const row = await withUser().where(reports.matching({ _id: id })).first();
      return row ? readWithUser(row) : null;
    },

    async deleteById(id) {
      return (await rowsOf().where({ id }).delete()) > 0;
    },

    /** Đếm theo trạng thái/loại/mức ưu tiên, 10 báo cáo mới nhất và thời gian xử lý trung bình (ms). */
    async stats() {
      const [total, byStatus, byType, byPriority, recent, [resolution]] = await Promise.all([
        countAll(),
        countBy('status'),
        countBy('type'),
        countBy('priority'),
        withUser().orderBy(NEWEST_FIRST).limit(10),
        rowsOf().where({ status: 'resolved' }).whereNotNull('resolved_at')
          .select(db.on().raw('AVG(TIMESTAMPDIFF(MICROSECOND, created_at, resolved_at)) / 1000 AS avgMs')),
      ]);
      return { total, byStatus, byType, byPriority, recentReports: recent.map(readWithUser), avgResolutionMs: resolution.avgMs };
    },
  };
};

export const reportRepository = createReportRepository();
