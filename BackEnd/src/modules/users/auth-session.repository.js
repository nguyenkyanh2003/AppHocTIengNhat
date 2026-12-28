import { database } from '../../shared/db/database.js';
import { authSessions } from '../../shared/db/tables.js';

/**
 * Mọi truy vấn MySQL của phiên đăng nhập. Điều kiện đúng/sai nằm **trong** lệnh ghi: hai
 * request làm mới cùng một token thì chỉ một request khớp, request kia nhận `null`.
 */
export const createAuthSessionRepository = ({ db = database } = {}) => {
  const sessions = () => db.on()(authSessions.name);
  const findOne = async (query) => authSessions.fromRow(await query.first());

  /** Token đã nghỉ của một phiên: vừa bị thay, hoặc bị thay trong lúc ân hạn. */
  const retired = (hash) => (query) => query.where({ previous_token_hash: hash }).orWhere({ superseded_token_hash: hash });

  const revokeWhere = (condition, { reason, at }) =>
    sessions().where(condition).whereNull('revoked_at').update(authSessions.changes({ revoked_at: at, revoked_reason: reason }));

  return {
    /** Mở phiên mới. Tiện tay dọn các phiên đã hết hạn của chính người đó để bảng không phình mãi. */
    async create({ userId, tokenHash, expiresAt }) {
      await sessions().where({ user_id: userId }).where('expires_at', '<', new Date()).delete();
      const row = authSessions.newRow({ user: userId, refresh_token_hash: tokenHash, expires_at: expiresAt });
      await sessions().insert(row);
      return findOne(sessions().where({ id: row.id }));
    },

    /** Middleware gọi ở mọi request: chỉ lấy trường cần để quyết định còn dùng được không. */
    findById(id) {
      return findOne(sessions().select(authSessions.columns(['user', 'expires_at', 'revoked_at'])).where({ id: String(id) }));
    },

    findByTokenHash(hash) {
      return findOne(sessions().where({ refresh_token_hash: hash }));
    },

    findByRetiredHash(hash) {
      return findOne(sessions().where(retired(hash)));
    },

    /** Thay refresh token, chỉ khi token hiện tại vẫn là [fromHash] và phiên chưa thu hồi. */
    async rotate({ id, fromHash, toHash, previousHash, previousRetiredAt, supersededHash, expiresAt, at }) {
      const won = await sessions().where({ id, refresh_token_hash: fromHash }).whereNull('revoked_at')
        .update(authSessions.changes({
          refresh_token_hash: toHash,
          previous_token_hash: previousHash,
          previous_retired_at: previousRetiredAt,
          superseded_token_hash: supersededHash,
          expires_at: expiresAt,
          last_used_at: at,
        }))
        .increment('rotation', 1);
      // Đọc lại theo token vừa ghi: nếu request khác đã kịp thay tiếp thì lượt này coi như thua.
      return won ? findOne(sessions().where({ id, refresh_token_hash: toHash })) : null;
    },

    revoke({ id, ...change }) {
      return revokeWhere({ id: String(id) }, change);
    },

    /** Đóng phiên bằng bất kỳ refresh token nào của nó: client có thể đã mất phản hồi làm mới. */
    revokeByTokenHash({ hash, ...change }) {
      return revokeWhere((query) => query.where({ refresh_token_hash: hash }).orWhere(retired(hash)), change);
    },

    revokeAllForUser({ userId, ...change }) {
      return revokeWhere({ user_id: userId }, change);
    },
  };
};

export const authSessionRepository = createAuthSessionRepository();
