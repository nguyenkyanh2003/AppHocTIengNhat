import { database } from '../../shared/db/database.js';
import { users, userStreaks } from '../../shared/db/tables.js';
import { dayKey, projectStreak } from '../streaks/streak-rules.js';

const SEARCHED_FIELDS = ['HoTen', 'Email', 'TenDangNhap'];
const NEWEST_FIRST = [{ column: 'created_at', order: 'desc' }, { column: 'id', order: 'desc' }];
const RECENTLY_ACTIVE_FIRST = [{ column: 'last_login_at', order: 'desc' }, { column: 'id', order: 'desc' }];

/**
 * Một dòng `users` theo hình dạng API: năm cột cài đặt gom vào `settings`, và `NgayTao` là
 * tên khác của ngày tạo mà app đang đọc.
 */
const readUser = (row) => {
  if (!row) return null;
  const { notificationsEnabled, soundEnabled, vibrateEnabled, language, theme, ...user } = users.fromRow(row);
  return { ...user, NgayTao: user.createdAt, settings: { notificationsEnabled, soundEnabled, vibrateEnabled, language, theme } };
};

/** Hồ sơ trả ra ngoài: không bao giờ kèm mật khẩu hay version phiên. */
const readPublicUser = (row) => {
  if (!row) return null;
  const { MatKhau, tokenVersion, ...user } = readUser(row);
  return user;
};

/** Chuỗi ngày đang hiển thị: phép chiếu tại ngày [today], chuỗi đã đứt là 0. */
const projectedStreak = (streak, today) =>
  projectStreak(
    {
      currentStreak: streak.current_streak,
      lastActivityDay: streak.last_activity_day,
      freezesAvailable: streak.freezes_available,
    },
    today,
  );

/** Mọi truy vấn MySQL của domain người dùng. */
export const createUserRepository = ({ db = database } = {}) => {
  const rowsOf = () => db.on()(users.name);
  const findOne = async (where) => readUser(await rowsOf().where(where).first());
  const findPublicById = async (id) => readPublicUser(await rowsOf().where({ id }).first());

  /** Ghi khi khớp [where], trả hồ sơ sau khi ghi; `null` khi không khớp. */
  const updateOne = async (where, set, { bumpVersion = false } = {}) => {
    const query = rowsOf().where(where).update(users.changes(set));
    if (bumpVersion) query.increment('token_version', 1);
    return (await query) ? findOne({ id: where.id }) : null;
  };

  const countAll = async (filter = {}) => {
    const [{ total }] = await rowsOf().where(users.matching(filter, SEARCHED_FIELDS)).count({ total: '*' });
    return total;
  };

  /** Số người theo từng giá trị của [column], sắp theo chữ: `[{ _id: giá trị, count }]`. */
  const countBy = (column) =>
    rowsOf().select({ _id: column }).count({ count: '*' }).groupBy(column).orderByRaw('CAST(?? AS CHAR)', [column]);

  const streaksOf = async (userIds) =>
    (await db.on()(userStreaks.name).whereIn('user_id', userIds)).map(userStreaks.fromRow);

  return {
    findByUsername: (username) => findOne({ username }),
    findByEmail: (email) => findOne({ email }),
    findByGoogleId: (googleId) => findOne({ google_id: googleId }),
    findById: (id) => findOne({ id }),

    /** Người đang gửi request: hồ sơ không mật khẩu, kèm `tokenVersion` để đối chiếu với token. */
    async findForAuthentication(id) {
      const user = await findOne({ id });
      if (!user) return null;
      const { MatKhau, ...rest } = user;
      return rest;
    },

    /**
     * Nối tài khoản Google, chỉ khi tài khoản chưa nối với ai. Trả `null` khi một request khác
     * vừa nối trước.
     */
    linkGoogle({ id, googleId }) {
      return updateOne({ id, google_id: null }, { google_id: googleId });
    },

    touchLastLogin({ id, at }) {
      return updateOne({ id }, { LanDangNhapCuoi: at });
    },

    /**
     * Đổi mật khẩu và thu hồi phiên cũ trong **một** lệnh ghi có điều kiện.
     *
     * Điều kiện version biến token đặt lại mật khẩu thành dùng-một-lần thật sự: hai request
     * cùng cầm một token thì chỉ request đầu khớp version, request sau không khớp dòng nào và
     * nhận `null`.
     */
    replacePasswordIfVersionMatches({ id, expectedVersion, passwordHash }) {
      return updateOne({ id, token_version: expectedVersion }, { MatKhau: passwordHash, password_set: true }, { bumpVersion: true });
    },

    /**
     * Đổi mật khẩu không qua token đặt lại: không cần khớp version, nhưng vẫn tăng version để
     * mọi access token đã phát của tài khoản đích hết hiệu lực.
     */
    replacePassword({ id, passwordHash }) {
      return updateOne({ id }, { MatKhau: passwordHash, password_set: true }, { bumpVersion: true });
    },

    async usernameTaken(username) {
      return Boolean(await rowsOf().where({ username }).first('id'));
    },

    async emailTaken({ email, excludeId }) {
      const query = rowsOf().where({ email });
      if (excludeId) query.whereNot({ id: excludeId });
      return Boolean(await query.first('id'));
    },

    async create(doc) {
      const row = users.newRow(doc);
      await rowsOf().insert(row);
      return findOne({ id: row.id });
    },

    findPublicById,

    async updateById({ id, set }) {
      await rowsOf().where({ id }).update(users.changes(set));
      return findPublicById(id);
    },

    /**
     * Xoá tài khoản. Mọi bảng dữ liệu cá nhân có khoá ngoại `ON DELETE CASCADE` tới `users`,
     * nên dữ liệu học mất theo trong cùng một lệnh; `tests/schema.test.js` giữ điều đó cho bảng
     * thêm sau này. Trả hồ sơ vừa xoá để dọn ảnh đại diện, không có tài khoản thì `null`.
     */
    async deleteById(id) {
      const user = await findPublicById(id);
      return user && (await rowsOf().where({ id }).delete()) ? user : null;
    },

    async findPage({ filter, skip, limit }) {
      const rows = await rowsOf().where(users.matching(filter, SEARCHED_FIELDS)).orderBy(NEWEST_FIRST).offset(skip).limit(limit);
      return rows.map(readPublicUser);
    },

    count: countAll,

    /** Đếm theo vai trò và trình độ, 10 tài khoản mới nhất và 10 người đăng nhập gần nhất. */
    async stats() {
      const [totalUsers, byRole, byStatus, byLevel, recentUsers, activeUsers] = await Promise.all([
        countAll(),
        countBy('role'),
        countBy('status'),
        countBy('jlpt_level'),
        rowsOf().orderBy(NEWEST_FIRST).limit(10),
        rowsOf().orderBy(RECENTLY_ACTIVE_FIRST).limit(10),
      ]);
      return {
        totalUsers, byRole, byStatus, byLevel,
        recentUsers: recentUsers.map(readPublicUser),
        activeUsers: activeUsers.map(readPublicUser),
      };
    },

    /**
     * Tóm tắt streak để trả kèm response đăng nhập — **chỉ đọc**.
     *
     * Đăng nhập 0 XP, không phải hoạt động học, và không được tạo bản ghi hay ghi đè chuỗi đã
     * đứt (spec §3.4). Chuỗi hiển thị là phép chiếu tại thời điểm đọc.
     */
    async readStreakSummary(userId, now = new Date()) {
      const [streak] = await streaksOf([userId]);
      if (!streak) return { current: 0, longest: 0, total_xp: 0, is_new_day: false, streak_broken: false };

      const view = projectedStreak(streak, dayKey(now));
      return {
        current: view.currentStreak,
        longest: streak.longest_streak,
        total_xp: streak.total_xp,
        is_new_day: false,
        streak_broken: view.broken,
      };
    },

    /**
     * XP và chuỗi ngày hiện tại của nhiều người, theo mã người dùng. Người chưa học gì không có
     * mặt trong kết quả.
     */
    async streakSummaries({ userIds, now = new Date() }) {
      const today = dayKey(now);
      return new Map((await streaksOf(userIds)).map((streak) => [
        streak.user,
        { total_xp: streak.total_xp, current_streak: projectedStreak(streak, today).currentStreak },
      ]));
    },
  };
};

export const userRepository = createUserRepository();

export default userRepository;
