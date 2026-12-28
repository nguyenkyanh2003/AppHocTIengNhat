import knex from 'knex';

import env from '../../config/env.js';

/** Cấu hình Knex cho một địa chỉ MySQL. Tách riêng để script và test dùng lại. */
export const knexConfig = ({ host, port, user, password, database: name, ssl }) => ({
  client: 'mysql2',
  connection: {
    host,
    port,
    user,
    password,
    database: name,
    // TiDB Cloud chỉ nhận kết nối mã hoá. Không mã hoá chỉ dùng khi MySQL ở cùng máy hoặc cùng
    // mạng Docker riêng, nên lấy khoá công khai để gửi mật khẩu qua chính đường đó là chấp nhận được.
    ...(ssl ? { ssl: { minVersion: 'TLSv1.2', rejectUnauthorized: true } } : { allowPublicKeyRetrieval: true }),
    charset: 'utf8mb4_bin',
    timezone: 'Z',
    decimalNumbers: true,
  },
  pool: {
    // TiDB Cloud cắt kết nối nhàn rỗi sau 340 giây: tự đóng sớm hơn để không cầm kết nối chết.
    min: 0,
    max: 10,
    idleTimeoutMillis: 60_000,
    // READ COMMITTED: mỗi câu đọc trong giao dịch thấy dữ liệu mới nhất đã chốt, nên lượt
    // thua khi so khớp đọc lại được bản của lượt thắng thay vì bản chụp cũ.
    afterCreate(connection, done) {
      connection.query("SET SESSION transaction_isolation = 'READ-COMMITTED', time_zone = '+00:00'", (error) => done(error, connection));
    },
  },
});

/** Mở giao dịch; lỗi của `COMMIT` được trả cho người gọi `commit()`. */
export const beginOn = async (db) => {
  const transaction = await db.transaction();
  const commit = transaction.commit.bind(transaction);
  transaction.commit = async () => {
    const finished = transaction.executionPromise;
    await commit();
    await finished;
  };
  return transaction;
};

let pool;

/**
 * Kết nối dùng chung. Mở ở lần dùng đầu tiên, để nạp một module (vd. trong test với
 * repository giả) không kéo theo kết nối tới MySQL.
 */
export const database = {
  /** Đang trong giao dịch thì dùng giao dịch đó, không thì lấy kết nối từ pool. */
  on(session) {
    if (session) return session;
    pool ??= knex(knexConfig(env.mysql));
    return pool;
  },

  begin() {
    return beginOn(this.on());
  },

  /** Thử một câu truy vấn, để sai địa chỉ hay mật khẩu thì server dừng ngay lúc khởi động. */
  async check() {
    await this.on().raw('SELECT 1');
  },

  async close() {
    await pool?.destroy();
    pool = undefined;
  },
};

export default database;
