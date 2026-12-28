import { database } from '../../shared/db/database.js';
import { isDuplicateKeyError } from '../../shared/db/duplicate-key.js';
import { activityEvents, streakDays, users, userStreaks } from '../../shared/db/tables.js';
import { RetryTransaction } from '../../shared/db/unit-of-work.js';

/**
 * Truy cập dữ liệu streak: nhật ký hoạt động, lịch ngày, và tóm tắt.
 *
 * Hai quyết định định hình cả tầng này:
 *
 * **1. Nhật ký chống trùng bằng khoá duy nhất** `(user_id, event_key)` (spec §3.1). Câu hỏi
 * "hoạt động này đã được ghi chưa" do cơ sở dữ liệu trả lời ngay lúc `INSERT`, không có khe
 * hở giữa lúc đọc và lúc ghi.
 *
 * **2. Mọi lần ghi của một người xếp hàng ở dòng tóm tắt** của người đó. Đọc tóm tắt trong
 * giao dịch là khoá dòng tới khi chốt, nên hai thiết bị cùng học không ghi đè nhau. Lệnh ghi
 * vẫn so `revision` (spec §3.5), để một lời gọi ngoài giao dịch cũng không ghi đè mù.
 */

/** Trần số bản ghi một lần đọc được phép trả, để không ai xin cả bảng. */
const MAX_PAGE_SIZE = 200;
const DEFAULT_PAGE_SIZE = 20;

const DAY_STATUSES = new Set(['studied', 'frozen', 'legacy']);

/** Loại event dùng để chép lịch sử XP của cơ chế cũ vào nhật ký (spec §4.1 bước 5). */
export const LEGACY_XP_TYPE = 'legacy.xp';

const EVENT_KEY = 'uq_events_key';

const pageSize = (limit) => {
  const value = Number.isSafeInteger(limit) && limit > 0 ? limit : DEFAULT_PAGE_SIZE;
  return Math.min(value, MAX_PAGE_SIZE);
};

export const createStreakRepository = ({ db = database } = {}) => {
  const summaries = (session) => db.on(session)(userStreaks.name);
  const events = (session) => db.on(session)(activityEvents.name);
  const days = (session) => db.on(session)(streakDays.name);

  /** Trong giao dịch thì khoá dòng: người đọc sắp ghi lại chính nó. */
  const findByUser = async ({ userId, session }) => {
    const query = summaries(session).where({ user_id: userId }).first();
    return userStreaks.fromRow(await (session ? query.forUpdate() : query));
  };

  const sumXp = async (query) => {
    const [{ total }] = await query.sum({ total: 'xp_delta' });
    return total ?? 0;
  };

  return {
    /** Đọc tóm tắt hiện tại, không ghi gì và không tiêu băng. */
    findByUser,

    /**
     * Ghi một hoạt động vào nhật ký.
     *
     * Đụng khoá `(user_id, event_key)` nghĩa là một giao dịch khác vừa ghi đúng hoạt động
     * này. Không trả về như một câu trả lời, vì caller có thể đã ghi phần nghiệp vụ (bài
     * nộp, lịch ôn) trong cùng giao dịch: chạy lại **cả** giao dịch, lần đó tra khoá thấy
     * event đã có và đi nhánh trùng mà không ghi gì. Trùng khoá khác thì là lỗi thật.
     */
    async insertEvent({
      userId, eventKey, type, sourceId, occurredAt, dayKey, xpDelta = 0, reason, countsAsStudy = false, policyVersion, receipt, session,
    }) {
      const row = activityEvents.newRow({
        user: userId,
        event_key: eventKey,
        type,
        source_id: sourceId,
        occurred_at: occurredAt,
        day_key: dayKey,
        xp_delta: xpDelta,
        reason,
        counts_as_study: countsAsStudy,
        policy_version: policyVersion,
        receipt,
      });
      try {
        await events(session).insert(row);
      } catch (error) {
        if (!isDuplicateKeyError(error, EVENT_KEY)) throw error;
        throw new RetryTransaction('Hoạt động này đã được ghi.', { cause: error });
      }
      return row.id;
    },

    /**
     * Ghi tóm tắt có điều kiện: chỉ thành công nếu `revision` vẫn đúng bằng giá trị vừa
     * đọc. Trả `null` khi thua — caller đọc lại rồi thử lại. Số cộng dồn (`total_xp`,
     * `total_active_days`) được cộng ngay trong lệnh ghi thay vì đặt giá trị tính sẵn.
     */
    async casSummary({ userId, expectedRevision, patch = {}, inc = {}, session }) {
      const won = await summaries(session)
        .where({ user_id: userId, revision: expectedRevision })
        .update(userStreaks.changes(patch))
        .increment(userStreaks.toRow({ ...inc, revision: 1 }));
      return won ? findByUser({ userId, session }) : null;
    },

    /**
     * Tóm tắt của người học, tạo nếu chưa có. Trong giao dịch, dòng này bị khoá tới khi chốt,
     * kể cả khi vừa được tạo: hai hoạt động đầu tiên của một người vẫn xếp hàng.
     */
    async ensureSummary({ userId, session }) {
      await summaries(session).insert(userStreaks.newRow({ user: userId })).onConflict('user_id').merge(['user_id']);
      return findByUser({ userId, session });
    },

    /**
     * Ghi nhận một ngày trong lịch, cộng dồn các số đếm trong ngày.
     *
     * `studied` ghi đè `status`: một ngày đang là `legacy` mà có hoạt động thật phải được
     * nâng lên `studied` (spec §3.2). `frozen`/`legacy` thì không được hạ cấp một ngày đã
     * chứng minh là có học. `origin` chỉ đặt lúc tạo: ngày legacy được nâng cấp vẫn giữ dấu
     * nguồn, nhờ đó không bị cộng độ dài chuỗi lần thứ hai.
     */
    async upsertDay({
      userId, dayKey, status, origin = 'activity', incDirectXp = 0, incReviewCount = 0, incCorrect = 0, incWrong = 0, session,
    }) {
      if (!DAY_STATUSES.has(status)) throw new RangeError(`status ngày không hợp lệ: ${status}`);

      const counts = {
        direct_xp: incDirectXp,
        review_count: incReviewCount,
        correct_self_reports: incCorrect,
        wrong_self_reports: incWrong,
      };
      const row = streakDays.newRow({ user: userId, day_key: dayKey, status, origin, ...counts });
      const added = Object.entries(counts).filter(([, amount]) => amount !== 0)
        .map(([column, amount]) => [column, db.on(session).raw('?? + ?', [`${streakDays.name}.${column}`, amount])]);
      await days(session).insert(row).onConflict(['user_id', 'day_key']).merge({
        ...(status === 'studied' && { status }),
        ...Object.fromEntries(added),
        updated_at: row.updated_at,
      });
    },

    /**
     * Nhật ký hoạt động, mới nhất trước, phân trang bằng **cursor hai khoá**.
     *
     * Không dùng `OFFSET`: một event mới ghi trong lúc người dùng đang lật trang sẽ đẩy
     * toàn bộ danh sách xuống một dòng, làm trang sau lặp lại bản ghi cuối của trang trước.
     *
     * Cursor phải gồm **cả** `_id`: các event ghi trong cùng một giao dịch có `occurred_at`
     * bằng nhau, nên chỉ so thời gian thì hoặc bỏ sót hoặc lặp đúng nhóm đó.
     *
     * `asOf` ghim danh sách vào một mốc thời gian để cả chuỗi trang nhìn cùng một ảnh chụp;
     * `withXpOnly` là "lịch sử XP" (spec §3.2).
     */
    async listEvents({ userId, cursor, limit, asOf, withXpOnly = false }) {
      const query = events().where({ user_id: userId })
        .orderBy([{ column: 'occurred_at', order: 'desc' }, { column: 'id', order: 'desc' }])
        .limit(pageSize(limit));
      if (asOf) query.where('occurred_at', '<=', asOf);
      if (withXpOnly) query.whereNot('xp_delta', 0);
      if (cursor) {
        query.where((older) => older.where('occurred_at', '<', cursor.occurredAt)
          .orWhere((sameTime) => sameTime.where('occurred_at', cursor.occurredAt).where('id', '<', cursor.id)));
      }
      return (await query).map(activityEvents.fromRow);
    },

    /** Lịch học trong một khoảng ngày (bao gồm hai đầu), mới nhất trước. */
    async listDays({ userId, from, to, cursor, limit }) {
      const query = days().where({ user_id: userId }).orderBy('day_key', 'desc').limit(pageSize(limit));
      if (from) query.where('day_key', '>=', from);
      if (to) query.where('day_key', '<=', to);
      // Cursor của lịch chỉ cần một khoá: `day_key` đã là duy nhất theo user.
      if (cursor) query.where('day_key', '<', cursor);
      return (await query).map(streakDays.fromRow);
    },

    /** Một ngày trong lịch của user; `null` khi ngày đó chưa có bản ghi. */
    async findDay({ userId, dayKey }) {
      return streakDays.fromRow(await days().where({ user_id: userId, day_key: dayKey }).first());
    },

    /** Ngày sớm nhất có trong lịch của user — mốc dừng khi export đọc ngược từng năm. */
    async findFirstDayKey({ userId }) {
      const [{ first }] = await days().where({ user_id: userId }).min({ first: 'day_key' });
      return first;
    },

    /**
     * Tổng XP một nguồn (một bài tập, một đề) đã cho user này — đầu vào của trần XP theo
     * nguồn (`rewardFor` trong `streak-policy.js`).
     */
    sourceXp({ userId, type, sourceId, session }) {
      return sumXp(events(session).where({ user_id: userId, type, source_id: sourceId }));
    },

    /**
     * Event đã ghi theo đúng khoá lần xảy ra. Là nguồn của receipt khi client nộp lại cùng
     * một bài: đọc ở đây để trả lại đúng kết quả đã chấm thay vì chấm lần hai (spec §3.3).
     */
    async findEventByKey({ userId, eventKey, session }) {
      return activityEvents.fromRow(await events(session).where({ user_id: userId, event_key: eventKey }).first());
    },

    /**
     * Bảng xếp hạng trọn đời. `id` là khoá phụ cuối cùng để hai người bằng điểm không đổi
     * chỗ cho nhau giữa hai lần tải.
     */
    async topByTotalXp({ limit, excludeUserIds = [] }) {
      const rows = await summaries().whereNotIn('user_id', excludeUserIds)
        .orderBy([{ column: 'total_xp', order: 'desc' }, { column: 'current_streak', order: 'desc' }, 'id'])
        .limit(limit);
      return rows.map(userStreaks.fromRow);
    },

    /** Số người xếp trên, theo **đúng** thứ tự của `topByTotalXp` kể cả khoá phụ và người bị loại. */
    async countRankedAbove({ totalXp, currentStreak, id, excludeUserIds = [] }) {
      const [{ above }] = await summaries().whereNotIn('user_id', excludeUserIds)
        .where((ahead) => ahead.where('total_xp', '>', totalXp)
          .orWhere((sameXp) => sameXp.where('total_xp', totalXp).where('current_streak', '>', currentStreak))
          .orWhere((tied) => tied.where({ total_xp: totalXp, current_streak: currentStreak }).where('id', '<', id)))
        .count({ above: '*' });
      return above;
    },

    /**
     * XP từng user kiếm được trong một khoảng ngày lịch Việt Nam: `[{ _id: userId, total }]`.
     *
     * Cộng theo `day_key` chứ không theo `occurred_at`: `day_key` đã là kết quả quy đổi múi
     * giờ một lần lúc ghi, đường đọc không phải quy đổi lại.
     */
    sumXpByUserBetween({ fromDay, toDay }) {
      return events().whereBetween('day_key', [fromDay, toDay]).whereNot('xp_delta', 0)
        .select({ _id: 'user_id' }).sum({ total: 'xp_delta' }).groupBy('user_id');
    },

    /**
     * Quản trị viên không xếp hạng: họ thử tính năng chứ không học, điểm thử đẩy người học
     * thật xuống.
     */
    unrankedUserIds() {
      return db.on()(users.name).where({ role: 'admin' }).pluck('id');
    },

    async findSummaries({ userIds }) {
      return (await summaries().whereIn('user_id', userIds)).map(userStreaks.fromRow);
    },

    /**
     * Chỉ những trường bảng xếp hạng hiển thị. Không có email: bảng xếp hạng được mọi người
     * dùng xem, và email của người khác không phải thứ họ cần.
     */
    async findUsersByIds(ids) {
      const rows = await db.on()(users.name).select(users.columns(['TenDangNhap', 'HoTen', 'AnhDaiDien'])).whereIn('id', ids);
      return rows.map(users.fromRow);
    },
  };
};

/** Bản dựng sẵn dùng kết nối thật, cho service không cần tự lắp tham số. */
export const streakRepository = createStreakRepository();

export default streakRepository;
