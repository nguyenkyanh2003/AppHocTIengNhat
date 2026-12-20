import bcrypt from 'bcrypt';

import { unitOfWork as defaultUnitOfWork } from '../../shared/db/unit-of-work.js';
import { imageStore } from '../../shared/files/image-store.js';
import { ApiError } from '../../shared/http/api-error.js';
import { toSkip } from '../../shared/http/pagination.js';
import { withoutUndefined } from '../../shared/utils/object.js';
import { escapeRegExp } from '../../shared/utils/regexp.js';
import { getVietnamTime } from '../../shared/utils/timezone.js';
import { accountDataRepository } from './account-data.repository.js';
import { googleIdentity } from './google-identity.js';
import { publicUser } from './public-user.js';
import { userRepository } from './user.repository.js';

const BCRYPT_ROUNDS = 10;

/** Tên trường client gửi -> field tiếng Việt của model `User`. */
const PROFILE_FIELDS = Object.freeze({
  hoTen: 'HoTen',
  email: 'Email',
  trinhDo: 'TrinhDo',
  soDienThoai: 'SoDienThoai',
  diaChi: 'DiaChi',
  gioiTinh: 'GioiTinh',
  ngaySinh: 'NgaySinh',
  vaiTro: 'VaiTro',
  trangThai: 'TrangThai',
});

const toModelFields = (changes) =>
  Object.fromEntries(Object.entries(changes).map(([field, value]) => [PROFILE_FIELDS[field], value]));

/** Người chưa học gì: chưa có `UserStreak`. */
const NO_STREAK = Object.freeze({ total_xp: 0, current_streak: 0 });

const userNotFound = () => ApiError.notFound('Người dùng không tồn tại.');
const emailTaken = () => ApiError.conflict('Email đã được sử dụng.', { code: 'DUPLICATE_EMAIL' });

const isAdmin = (actor) => actor?.VaiTro === 'admin';
const isSelf = (actor, userId) => String(actor?._id) === String(userId);

/**
 * Tài khoản và hồ sơ người dùng (ngoài các luồng xác thực ở
 * `user-auth.service.js`): đăng ký, xem/sửa hồ sơ, ảnh đại diện và phần quản trị.
 */
export const createUserService = ({
  repository = userRepository,
  accountData = accountDataRepository,
  unitOfWork = defaultUnitOfWork,
  passwordHasher = {
    hash: (plain) => bcrypt.hash(plain, BCRYPT_ROUNDS),
    compare: (plain, hashed) => bcrypt.compare(plain, hashed),
  },
  google = googleIdentity,
  now = getVietnamTime,
  images = imageStore,
} = {}) => {
  const found = (user) => {
    if (!user) throw userNotFound();
    return publicUser(user);
  };

  const requireFreeEmail = async (email, excludeId) => {
    if (email && (await repository.emailTaken({ email, excludeId }))) throw emailTaken();
  };

  /** Người dùng tự xem/sửa hồ sơ của mình; quản trị viên xem/sửa được mọi hồ sơ. */
  const requireSelfOrAdmin = (actor, userId, action) => {
    if (!isSelf(actor, userId) && !isAdmin(actor)) throw ApiError.forbidden(`Bạn không có quyền ${action} hồ sơ này.`);
  };

  const update = async (userId, changes) => {
    await requireFreeEmail(changes.email, userId);
    return found(await repository.updateById({ id: userId, set: toModelFields(changes) }));
  };

  /**
   * Xoá tài khoản cùng mọi dữ liệu học trong một transaction: hỏng giữa chừng thì
   * không còn tài khoản mất nửa dữ liệu. Ảnh đại diện là tệp, xoá sau khi commit.
   */
  const erase = async (userId) => {
    const removed = await unitOfWork.run(({ session }) => accountData.eraseAccount({ userId, session }));
    if (!removed) throw userNotFound();
    await images.remove(removed.AnhDaiDien);
  };

  /** Đúng chủ tài khoản đang thao tác, không chỉ là người cầm máy còn phiên đăng nhập. */
  const confirmOwner = async (user, { password, idToken }) => {
    if (user.password_set === false) {
      if (!idToken) throw ApiError.badRequest('Vui lòng xác nhận bằng Google.', { code: 'GOOGLE_REQUIRED' });
      const { googleId } = await google.verify(idToken);
      if (googleId !== user.google_id) {
        throw ApiError.forbidden('Đây không phải tài khoản Google bạn dùng để đăng nhập.', { code: 'WRONG_GOOGLE_ACCOUNT' });
      }
      return;
    }
    if (!password) throw ApiError.badRequest('Vui lòng nhập mật khẩu.');
    if (!(await passwordHasher.compare(password, user.MatKhau))) {
      throw ApiError.forbidden('Mật khẩu không đúng.', { code: 'WRONG_PASSWORD' });
    }
  };

  return {
    /**
     * Tên đăng nhập và email đã có người dùng hay chưa, hỏi trước khi sang bước
     * chọn trình độ. Không thay cho kiểm tra trong [register]: giữa hai lần gọi
     * vẫn có thể có người đăng ký trước.
     */
    async checkRegistration({ username, email }) {
      const [usernameTaken, emailTaken] = await Promise.all([
        repository.usernameTaken(username),
        repository.emailTaken({ email }),
      ]);
      return { username_taken: usernameTaken, email_taken: emailTaken };
    },

    async register({ username, hoTen, email, password, trinhDo = 'N5' }) {
      if (await repository.usernameTaken(username)) {
        throw ApiError.conflict('Tên đăng nhập đã tồn tại.', { code: 'DUPLICATE_USERNAME' });
      }
      await requireFreeEmail(email);
      const at = now();
      return publicUser(
        await repository.create({
          TenDangNhap: username,
          HoTen: hoTen,
          Email: email,
          MatKhau: await passwordHasher.hash(password),
          TrinhDo: trinhDo,
          VaiTro: 'user',
          NgayTao: at,
          LanDangNhapCuoi: at,
        }),
      );
    },

    async profile({ actor, userId }) {
      requireSelfOrAdmin(actor, userId, 'xem');
      return found(await repository.findPublicById(userId));
    },

    async updateProfile({ actor, userId, changes }) {
      requireSelfOrAdmin(actor, userId, 'sửa');
      return update(userId, changes);
    },

    /**
     * Ảnh đại diện chỉ đổi được của chính mình. Kiểm quyền trước khi lưu tệp;
     * lưu xong ảnh mới thì ảnh cũ bị xoá.
     */
    async setAvatar({ actor, userId, image }) {
      if (!isSelf(actor, userId)) throw ApiError.forbidden('Không có quyền cập nhật ảnh đại diện của người dùng khác.');
      const current = found(await repository.findPublicById(userId));
      return images.replace({
        folder: 'avatars',
        prefix: 'user',
        buffer: image,
        previous: current.AnhDaiDien,
        apply: async (avatar) => found(await repository.updateById({ id: userId, set: { AnhDaiDien: avatar } })),
      });
    },

    /** Từ khoá khớp nguyên văn trong họ tên, email hoặc tên đăng nhập. */
    async adminList({ page, limit, search, role, status, trinhDo }) {
      const pattern = search && { $regex: escapeRegExp(search), $options: 'i' };
      const filter = withoutUndefined({
        VaiTro: role,
        TrangThai: status,
        TrinhDo: trinhDo,
        $or: pattern ? [{ HoTen: pattern }, { Email: pattern }, { TenDangNhap: pattern }] : undefined,
      });
      const [items, total] = await Promise.all([
        repository.findPage({ filter, skip: toSkip({ page, limit }), limit }),
        repository.count(filter),
      ]);
      const streaks = await repository.streakSummaries({ userIds: items.map((item) => item._id), now: now() });
      const withStreak = (item) => ({ ...publicUser(item), ...(streaks.get(String(item._id)) ?? NO_STREAK) });
      return { items: items.map(withStreak), total, page, limit };
    },

    /**
     * Quản trị viên không đổi vai trò hay trạng thái của chính mình: người tự hạ
     * quyền có thể là quản trị viên cuối cùng, và khi đó không ai vào lại được.
     */
    async adminUpdate({ actor, userId, changes }) {
      if (isSelf(actor, userId) && (changes.vaiTro !== undefined || changes.trangThai !== undefined)) {
        throw ApiError.badRequest('Bạn không thể tự đổi vai trò hay khoá tài khoản của mình.');
      }
      return update(userId, changes);
    },

    /** Quản trị viên không tự xoá tài khoản đang dùng: tránh tự khoá mình khỏi hệ thống. */
    async adminRemove({ actor, userId }) {
      if (isSelf(actor, userId)) throw ApiError.badRequest('Bạn không thể tự xoá tài khoản của mình.');
      await erase(userId);
    },

    /**
     * Người học tự xoá tài khoản, xác nhận lại bằng mật khẩu (hoặc Google khi tài
     * khoản không có mật khẩu). Tài khoản quản trị thì không: xoá nhầm quản trị viên cuối cùng là không ai vào được trang quản trị.
     */
    async deleteOwnAccount({ actor, password, idToken }) {
      if (isAdmin(actor)) {
        throw ApiError.forbidden('Tài khoản quản trị không tự xoá được. Nhờ một quản trị viên khác xoá giúp.');
      }
      const user = await repository.findById(actor._id);
      if (!user) throw userNotFound();
      await confirmOwner(user, { password, idToken });
      await erase(user._id);
    },

    async adminStats() {
      const { recentUsers, activeUsers, ...counts } = await repository.stats();
      return { ...counts, recentUsers: recentUsers.map(publicUser), activeUsers: activeUsers.map(publicUser) };
    },
  };
};

export const userService = createUserService();
