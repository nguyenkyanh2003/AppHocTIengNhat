import { database } from '../../shared/db/database.js';
import { streakSettings } from '../../shared/db/tables.js';

/**
 * Truy cập cài đặt mục tiêu ngày và nhắc học.
 *
 * Không chạy trong giao dịch: mỗi lần lưu chỉ đụng một dòng, và chống ghi đè giữa hai
 * thiết bị đã có so khớp trên `revision`.
 */
export const createStreakSettingsRepository = ({ db = database } = {}) => {
  const rows = () => db.on()(streakSettings.name);
  const findByUser = async ({ userId }) => streakSettings.fromRow(await rows().where({ user_id: userId }).first());

  return {
    findByUser,

    /**
     * Tạo bản cài đặt đầu tiên. Trả `null` khi một request khác vừa tạo trước — caller đọc
     * lại rồi đi đường so khớp.
     */
    async create({ userId, fields }) {
      const row = streakSettings.newRow({ user: userId, ...fields, revision: 1 });
      await rows().insert(row).onConflict('user_id').merge(['user_id']);
      const saved = await findByUser({ userId });
      return saved?._id === row.id ? saved : null;
    },

    /** Ghi có điều kiện: chỉ thành công khi `revision` vẫn đúng bằng giá trị vừa đọc. */
    async cas({ userId, expectedRevision, patch }) {
      const won = await rows().where({ user_id: userId, revision: expectedRevision })
        .update(streakSettings.changes({ ...patch, revision: expectedRevision + 1 }));
      return won ? findByUser({ userId }) : null;
    },
  };
};

export const streakSettingsRepository = createStreakSettingsRepository();

export default streakSettingsRepository;
