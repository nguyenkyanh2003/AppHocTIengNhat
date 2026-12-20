import ActivityEvent from '../../../model/ActivityEvent.js';
import StreakDay from '../../../model/StreakDay.js';
import UserStreak from '../../../model/UserStreak.js';
import User from '../../../model/User.js';

/**
 * Truy cập dữ liệu streak: nhật ký hoạt động, lịch ngày, và tóm tắt.
 *
 * Hai quyết định định hình cả tầng này:
 *
 * **1. Ghi event trước, cập nhật tóm tắt sau** (spec §3.1). Thiết kế trước làm
 * ngược lại — CAS tóm tắt trước rồi mới ghi nhật ký — nên câu hỏi "hoạt động
 * này đã được ghi chưa" phải trả lời bằng cách đọc một mảng khoá rồi so, và
 * giữa lúc đọc và lúc ghi luôn có khe hở. Bây giờ chính lần `insert` là câu
 * trả lời: unique index `(user, event_key)` do Mongo bảo đảm, không có khe hở
 * nào để lọt.
 *
 * **2. CAS trên `revision`, không trên `last_activity_day`** (spec §3.5). Hai
 * hoạt động khác nhau trong cùng một ngày không làm đổi ngày, nên filter theo
 * ngày khớp cho cả hai request đồng thời và bản ghi sau đè mất bản ghi trước.
 * `revision` đổi ở mọi lần ghi nên chỉ đúng một bên thắng.
 *
 * Model nhận qua tham số (mặc định về model thật) để test thay bằng model giả,
 * không cần MongoDB — cùng khuôn với `srs.repository.js`.
 */

/** Trần số bản ghi một lần đọc được phép trả, để không ai xin cả collection. */
const MAX_PAGE_SIZE = 200;
const DEFAULT_PAGE_SIZE = 20;

const DAY_STATUSES = new Set(['studied', 'frozen', 'legacy']);

/**
 * Loại event migration dùng để chép `xp_history` cũ vào nhật ký (spec §4.1
 * bước 5). Có event loại này nghĩa là mảng cũ của user đã được chép.
 */
export const LEGACY_XP_TYPE = 'legacy.xp';

const isDuplicateOf = (error, field) =>
  error?.code === 11000 && Boolean(error?.keyPattern && field in error.keyPattern);

const pageSize = (limit) => {
  const value = Number.isSafeInteger(limit) && limit > 0 ? limit : DEFAULT_PAGE_SIZE;
  return Math.min(value, MAX_PAGE_SIZE);
};

export const createStreakRepository = ({
  UserStreak: streakModel = UserStreak,
  ActivityEvent: eventModel = ActivityEvent,
  StreakDay: dayModel = StreakDay,
  User: userModel = User,
} = {}) => ({
  /** Đọc tóm tắt hiện tại, không ghi gì và không tiêu băng. */
  findByUser({ userId, session }) {
    return streakModel.findOne({ user: userId }).session(session).lean();
  },

  /**
   * Ghi một hoạt động vào nhật ký. Trả về `null` nếu hoạt động đó **đã được
   * ghi rồi** — không phải lỗi, mà là câu trả lời.
   *
   * Chỉ nuốt E11000 đến từ đúng index `event_key`. Nuốt mọi E11000 sẽ che mất
   * lỗi thật nếu collection có thêm unique index khác sau này, và một lần ghi
   * hỏng bị bỏ qua im lặng là kiểu hỏng khó lần ngược nhất.
   *
   * Mảng `[doc]` là bắt buộc chứ không phải phong cách: theo chính cảnh báo
   * trong mã nguồn Mongoose (`Model.create`, gh-7535), `session` ở tham số
   * thứ hai chỉ có tác dụng khi tham số đầu là mảng. Truyền thẳng một object
   * khiến `session` bị bỏ qua lặng lẽ và bản ghi rơi ra ngoài transaction —
   * đúng thứ mà cả thiết kế này dựa vào.
   */
  async insertEvent({
    userId,
    eventKey,
    type,
    sourceId,
    occurredAt,
    dayKey,
    xpDelta = 0,
    reason,
    countsAsStudy = false,
    policyVersion,
    receipt,
    session,
  }) {
    const doc = {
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
    };
    // Chỉ đính receipt khi thật sự có: để `undefined` lọt vào doc thì Mongoose
    // vẫn tạo field rỗng, và mọi event thường đều mang theo một field thừa.
    if (receipt !== undefined) doc.receipt = receipt;

    try {
      const [saved] = await eventModel.create([doc], { session });
      return saved;
    } catch (error) {
      if (!isDuplicateOf(error, 'event_key')) throw error;

      // MongoDB **huỷ cả transaction** khi một lệnh ghi đụng unique index, nên
      // "trùng khoá" ở đây không thể trả về như một câu trả lời bình thường:
      // caller sẽ đi tiếp trên một session đã chết và lệnh kế tiếp nổ
      // "Transaction has been aborted".
      //
      // Gắn nhãn transient để `unitOfWork` chạy lại **cả** transaction. Lần
      // chạy lại tra khoá trước khi ghi, thấy event đã có, và đi nhánh trùng
      // mà không ghi gì. Đây đúng nghĩa transient: transaction này chưa để lại
      // gì ở server, và chạy lại là an toàn.
      throw Object.assign(new Error('Hoạt động này đã được ghi.'), {
        cause: error,
        errorLabels: ['TransientTransactionError'],
      });
    }
  },

  /**
   * Ghi tóm tắt có điều kiện: chỉ thành công nếu `revision` trong DB vẫn đúng
   * bằng giá trị vừa đọc. Trả `null` khi thua — caller đọc lại rồi thử lại.
   *
   * `$inc` cho mọi số cộng dồn (`total_xp`, `total_active_days`) thay vì `$set`
   * giá trị tuyệt đối tính từ một lần đọc trước đó: ngay cả khi CAS đã chặn
   * được ghi đồng thời, dùng `$inc` khiến phép ghi tự nó đúng, không phụ thuộc
   * vào việc bản đọc có còn tươi hay không.
   *
   * `runValidators: true` là bắt buộc: Mongoose **không** tự chạy validator
   * trên `findOneAndUpdate`, nên thiếu cờ này thì mọi `min`/`max`/`enum` khai
   * trong schema trở thành lời nói suông ở đúng đường ghi chính.
   */
  casSummary({ userId, expectedRevision, patch, inc, session }) {
    const update = { $inc: { ...inc, revision: 1 } };
    // `$set: {}` không phải no-op mà là lỗi cú pháp của Mongo ("'$set' is
    // empty") — chỉ đính khi có gì để đặt.
    if (patch && Object.keys(patch).length > 0) update.$set = patch;

    // Tóm tắt ghi trước cutover không có trường `revision`, và `revision: 0`
    // không khớp trường vắng mặt — thiếu nhánh này thì mọi user cũ thua CAS
    // mãi. `null` khớp cả trường vắng lẫn trường null. Chỉ mức 0 được nới:
    // revision đầu tiên được ghi là 1, nên từ đó filter lại chặt như cũ.
    const revision = expectedRevision === 0 ? { $in: [0, null] } : expectedRevision;

    return streakModel.findOneAndUpdate({ user: userId, revision }, update, {
      returnDocument: 'after',
      runValidators: true,
      lean: true,
      session,
    });
  },

  /**
   * Đảm bảo user có tóm tắt, tạo nếu chưa có.
   *
   * `upsert` vẫn có thể ném E11000 khi hai request đầu tiên của cùng một user
   * chạy song song: cả hai cùng không tìm thấy document, cùng chuyển sang
   * nhánh insert, và unique index `user` chặn bên chậm hơn. Bên thua chỉ cần
   * đọc lại — bên thắng vừa tạo đúng thứ nó cần (spec §3.5).
   */
  async ensureSummary({ userId, session }) {
    try {
      return await streakModel.findOneAndUpdate(
        { user: userId },
        { $setOnInsert: { user: userId } },
        { upsert: true, returnDocument: 'after', setDefaultsOnInsert: true, runValidators: true, lean: true, session },
      );
    } catch (error) {
      if (!isDuplicateOf(error, 'user')) throw error;
      return streakModel.findOne({ user: userId }).session(session).lean();
    }
  },

  /**
   * Ghi nhận một ngày trong lịch, cộng dồn các số đếm trong ngày.
   *
   * `studied` dùng `$set` cho `status`: một ngày đang là `legacy` mà có hoạt
   * động thật phải được nâng lên `studied` (spec §3.2). `frozen`/`legacy` thì
   * chỉ `$setOnInsert` — chúng không được phép hạ cấp một ngày đã chứng minh
   * là có học.
   *
   * `origin` luôn chỉ nằm trong `$setOnInsert`, kể cả với `studied`: ngày
   * legacy được nâng cấp vẫn giữ dấu nguồn của nó, nhờ đó migration biết ngày
   * đó đã được tính ở baseline và không cộng lại độ dài chuỗi lần thứ hai.
   */
  async upsertDay({
    userId,
    dayKey,
    status,
    origin = 'activity',
    incDirectXp = 0,
    incReviewCount = 0,
    incCorrect = 0,
    incWrong = 0,
    session,
  }) {
    // Chặn ngay tại đây thay vì để `runValidators` bắt ở nhánh insert: với
    // upsert, một `status` sai chỉ lộ ra khi bản ghi chưa tồn tại — nhánh
    // update sẽ ghi im lặng. Kiểm ở đây thì cả hai nhánh đều được chặn.
    //
    // Hàm `async` để lỗi này đi ra bằng **cùng một đường** với lỗi DB (promise
    // bị reject). Một hàm vừa ném đồng bộ vừa trả promise buộc mọi caller phải
    // bọc cả `try/catch` lẫn `.catch()` mới bắt hết.
    if (!DAY_STATUSES.has(status)) {
      throw new RangeError(`status ngày không hợp lệ: ${status}`);
    }

    const setOnInsert = { user: userId, day_key: dayKey, origin };
    const update = {};
    if (status === 'studied') update.$set = { status };
    else setOnInsert.status = status;
    update.$setOnInsert = setOnInsert;

    const inc = {};
    if (incDirectXp) inc.direct_xp = incDirectXp;
    if (incReviewCount) inc.review_count = incReviewCount;
    if (incCorrect) inc.correct_self_reports = incCorrect;
    if (incWrong) inc.wrong_self_reports = incWrong;
    if (Object.keys(inc).length > 0) update.$inc = inc;

    return dayModel.updateOne({ user: userId, day_key: dayKey }, update, {
      upsert: true,
      runValidators: true,
      session,
    });
  },

  /**
   * Nhật ký hoạt động, mới nhất trước, phân trang bằng **cursor hai khoá**.
   *
   * Không dùng `skip`: với `skip(n)` Mongo vẫn phải duyệt qua n bản ghi (chậm
   * dần theo số trang), và quan trọng hơn — một event mới ghi trong lúc người
   * dùng đang lật trang sẽ đẩy toàn bộ danh sách xuống một dòng, làm trang sau
   * lặp lại bản ghi cuối của trang trước.
   *
   * Cursor phải gồm **cả** `_id`: các event ghi trong cùng một transaction có
   * `occurred_at` bằng nhau, nên chỉ so thời gian thì hoặc bỏ sót (`$lt`) hoặc
   * lặp (`$lte`) đúng nhóm đó.
   *
   * `asOf` ghim danh sách vào một mốc thời gian để cả chuỗi trang nhìn cùng
   * một ảnh chụp; `withXpOnly` là cách dựng "lịch sử XP" mà không cần
   * collection thứ hai chứa dữ liệu trùng (spec §3.2).
   */
  listEvents({ userId, cursor, limit, asOf, withXpOnly = false }) {
    const filter = { user: userId };
    if (asOf) filter.occurred_at = { $lte: asOf };
    if (withXpOnly) filter.xp_delta = { $ne: 0 };
    if (cursor) {
      filter.$or = [
        { occurred_at: { $lt: cursor.occurredAt } },
        { occurred_at: cursor.occurredAt, _id: { $lt: cursor.id } },
      ];
    }

    return eventModel
      .find(filter)
      .sort({ occurred_at: -1, _id: -1 })
      .limit(pageSize(limit))
      .lean();
  },

  /** Lịch học trong một khoảng ngày (bao gồm hai đầu), mới nhất trước. */
  listDays({ userId, from, to, cursor, limit }) {
    const range = {};
    if (from) range.$gte = from;
    if (to) range.$lte = to;
    // Cursor của lịch chỉ cần một khoá: `day_key` đã là duy nhất theo user.
    if (cursor) range.$lt = cursor;

    const filter = { user: userId };
    if (Object.keys(range).length > 0) filter.day_key = range;

    return dayModel.find(filter).sort({ day_key: -1 }).limit(pageSize(limit)).lean();
  },

  /** Một ngày trong lịch của user; `null` khi ngày đó chưa có bản ghi. */
  findDay({ userId, dayKey }) {
    return dayModel.findOne({ user: userId, day_key: dayKey }).lean();
  },

  /** Ngày sớm nhất có trong lịch của user — mốc dừng khi export đọc ngược từng năm. */
  async findFirstDayKey({ userId }) {
    const first = await dayModel.findOne({ user: userId }).sort({ day_key: 1 }).select('day_key').lean();
    return first?.day_key ?? null;
  },

  /**
   * Tổng XP trong một khoảng ngày — nguồn cho leaderboard theo kỳ.
   *
   * Cộng theo `day_key` chứ không theo `occurred_at`: kỳ của bảng xếp hạng là
   * kỳ theo **lịch Việt Nam**, và `day_key` đã là kết quả quy đổi múi giờ một
   * lần lúc ghi. Lọc lại theo mốc UTC ở đây sẽ đưa phép đổi múi giờ trở lại
   * đường đọc, đúng chỗ lỗi cũ đã nằm.
   */
  async sumXpBetween({ userId, fromDay, toDay, session }) {
    const rows = await eventModel.aggregate(
      [
        { $match: { user: userId, day_key: { $gte: fromDay, $lte: toDay }, xp_delta: { $ne: 0 } } },
        { $group: { _id: null, total: { $sum: '$xp_delta' } } },
      ],
      { session },
    );
    // Kỳ không có hoạt động nào là 0 XP, không phải `undefined` — aggregate
    // trả mảng rỗng chứ không trả một dòng tổng bằng 0.
    return rows[0]?.total ?? 0;
  },

  /**
   * Tổng XP một nguồn (một bài tập, một đề) đã cho user này — đầu vào của
   * trần XP theo nguồn (`rewardFor` trong `streak-policy.js`).
   *
   * `find` chứ không `aggregate` như `sumXpBetween`: Mongoose chỉ ép `user`
   * sang ObjectId ở `find`, và một id dạng chuỗi lọt vào `$match` sẽ khớp 0
   * bản ghi — trần lặng lẽ mất tác dụng. Mỗi nguồn chỉ có vài event có XP nên
   * cộng ở đây không tốn gì.
   */
  async sourceXp({ userId, type, sourceId, session }) {
    const events = await eventModel
      .find({ user: userId, type, source_id: sourceId, xp_delta: { $ne: 0 } })
      .select('xp_delta')
      .session(session)
      .lean();
    return events.reduce((total, event) => total + (event.xp_delta ?? 0), 0);
  },

  /**
   * Event đã ghi theo đúng khoá lần xảy ra. Là nguồn của receipt khi client
   * nộp lại cùng một bài: đọc ở đây để trả lại đúng kết quả đã chấm thay vì
   * chấm lần hai (spec §3.3).
   */
  findEventByKey({ userId, eventKey, session }) {
    return eventModel.findOne({ user: userId, event_key: eventKey }).session(session).lean();
  },

  /** Migration đã chép lịch sử XP cũ của user này vào nhật ký chưa. */
  async hasLegacyImport({ userId }) {
    return Boolean(await eventModel.exists({ user: userId, type: LEGACY_XP_TYPE }));
  },

  /** Những user đã được chép lịch sử cũ — bảng xếp hạng không đọc mảng cũ của họ nữa. */
  usersWithLegacyImport() {
    return eventModel.distinct('user', { type: LEGACY_XP_TYPE });
  },

  /**
   * Bảng xếp hạng trọn đời. `_id` là khoá phụ cuối cùng để hai người bằng điểm
   * không đổi chỗ cho nhau giữa hai lần tải.
   */
  topByTotalXp({ limit, excludeUserIds = [] }) {
    return streakModel
      .find({ user: { $nin: excludeUserIds } })
      .sort({ total_xp: -1, current_streak: -1, _id: 1 })
      .limit(limit)
      .lean();
  },

  /** Số người xếp trên, theo **đúng** thứ tự của `topByTotalXp` kể cả khoá phụ và người bị loại. */
  countRankedAbove({ totalXp, currentStreak, id, excludeUserIds = [] }) {
    return streakModel.countDocuments({
      user: { $nin: excludeUserIds },
      $or: [
        { total_xp: { $gt: totalXp } },
        { total_xp: totalXp, current_streak: { $gt: currentStreak } },
        { total_xp: totalXp, current_streak: currentStreak, _id: { $lt: id } },
      ],
    });
  },

  /** XP từng user kiếm được trong một khoảng ngày lịch Việt Nam. */
  sumXpByUserBetween({ fromDay, toDay }) {
    return eventModel.aggregate([
      { $match: { day_key: { $gte: fromDay, $lte: toDay }, xp_delta: { $ne: 0 } } },
      { $group: { _id: '$user', total: { $sum: '$xp_delta' } } },
    ]);
  },

  /**
   * XP ghi theo cơ chế cũ (mảng `xp_history`) kể từ một mốc, cho những user
   * chưa được migration chép sang nhật ký. Hết tác dụng khi migration xong và
   * mảng cũ bị bỏ (spec §4.1 bước 8).
   */
  sumLegacyXpByUserSince({ since, excludeUserIds }) {
    return streakModel.aggregate([
      { $match: { user: { $nin: excludeUserIds } } },
      { $unwind: '$xp_history' },
      { $match: { 'xp_history.earned_at': { $gte: since } } },
      { $group: { _id: '$user', total: { $sum: '$xp_history.amount' } } },
    ]);
  },

  /**
   * Những ai có streak mà không xếp hạng:
   * - quản trị: họ thử tính năng chứ không học, điểm thử đẩy người học thật xuống;
   * - tài khoản đã xoá mà streak cũ còn sót: lên bảng chỉ là một dòng không tên.
   */
  async unrankedUserIds() {
    const ids = await streakModel.distinct('user');
    const ranked = await userModel.distinct('_id', { _id: { $in: ids }, VaiTro: { $ne: 'admin' } });
    const isRanked = new Set(ranked.map(String));
    return ids.filter((id) => !isRanked.has(String(id)));
  },

  findSummaries({ userIds }) {
    return streakModel.find({ user: { $in: userIds } }).lean();
  },

  /**
   * Chỉ những trường bảng xếp hạng hiển thị. Không có email: bảng xếp hạng
   * được mọi người dùng xem, và email của người khác không phải thứ họ cần.
   */
  findUsersByIds(ids) {
    return userModel.find({ _id: { $in: ids } }).select('TenDangNhap HoTen AnhDaiDien').lean();
  },
});

/** Bản dựng sẵn dùng model thật, cho service không cần tự lắp tham số. */
export const streakRepository = createStreakRepository();

export default streakRepository;
