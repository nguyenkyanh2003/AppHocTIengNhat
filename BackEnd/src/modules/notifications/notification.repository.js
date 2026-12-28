import { database } from '../../shared/db/database.js';
import { notifications, users } from '../../shared/db/tables.js';

const NEWEST_FIRST = [{ column: 'created_at', order: 'desc' }, { column: 'id', order: 'desc' }];

/**
 * Mọi truy vấn MySQL của thông báo. Thao tác trên một thông báo luôn kèm `recipient` trong
 * điều kiện, để không bao giờ chạm bản ghi của người khác.
 */
export const createNotificationRepository = ({ db = database } = {}) => {
  const rowsOf = (session) => db.on(session)(notifications.name);
  const findOne = async (filter, session) => notifications.fromRow(await rowsOf(session).where(notifications.matching(filter)).first());

  return {
    async findPage({ filter, skip, limit }) {
      const rows = await rowsOf().where(notifications.matching(filter)).orderBy(NEWEST_FIRST).offset(skip).limit(limit);
      return rows.map(notifications.fromRow);
    },

    async count(filter) {
      const [{ total }] = await rowsOf().where(notifications.matching(filter)).count({ total: '*' });
      return total;
    },

    /** Chỉ khớp bản **chưa đọc**, nên đọc lại không ghi đè `read_at`; `null` khi không khớp. */
    async markRead({ id, recipient, readAt }) {
      const changed = await rowsOf().where({ id, recipient_id: recipient, is_read: false })
        .update(notifications.changes({ is_read: true, read_at: readAt }));
      return changed ? findOne({ _id: id, recipient }) : null;
    },

    findOwned: ({ id, recipient }) => findOne({ _id: id, recipient }),

    markAllRead({ recipient, readAt }) {
      return rowsOf().where({ recipient_id: recipient, is_read: false })
        .update(notifications.changes({ is_read: true, read_at: readAt }));
    },

    deleteOwned({ id, recipient }) {
      return rowsOf().where({ id, recipient_id: recipient }).delete();
    },

    /** `session` để ghi cùng giao dịch với việc gây ra thông báo (vd. cấp huy hiệu). */
    async create(doc, { session } = {}) {
      const row = notifications.newRow(doc);
      await rowsOf(session).insert(row);
      return findOne({ _id: row.id }, session);
    },

    async insertMany(docs) {
      await rowsOf().insert(docs.map((doc) => notifications.newRow(doc)));
      return docs.length;
    },

    async userExists(id) {
      return Boolean(await db.on()(users.name).where({ id }).first('id'));
    },

    /** Người học còn nhận được thông báo chung: không phải admin, chưa bị khoá hay cấm. */
    findBroadcastRecipientIds() {
      return db.on()(users.name).where({ role: 'user' }).whereNotIn('status', ['locked', 'banned']).pluck('id');
    },
  };
};

export const notificationRepository = createNotificationRepository();
