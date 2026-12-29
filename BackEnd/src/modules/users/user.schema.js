import { z } from 'zod';
import { paginationQuery } from '../../shared/http/pagination.js';
import { jlptLevel, recordId, optionalQuery } from '../../shared/http/schemas.js';

/**
 * Độ dài tối thiểu của mật khẩu — **một** ngưỡng cho đăng ký, đặt lại và đổi
 * mật khẩu; Flutter giữ cùng số trong `PasswordPolicy.minLength`. Đăng nhập
 * không kiểm độ dài: tài khoản cũ đặt mật khẩu ngắn hơn vẫn phải vào được.
 */
export const PASSWORD_MIN_LENGTH = 8;

/**
 * Chữ Latinh có dấu (gồm đ, ơ, ư) và dấu rời. Ô mật khẩu che nội dung nên bộ gõ
 * tiếng Việt bật sẵn đổi `as` thành `á` mà người gõ không thấy, rồi không đăng
 * nhập lại được ở máy khác. Chỉ chặn mật khẩu **mới**; đăng nhập không kiểm, vì
 * tài khoản cũ lỡ có dấu vẫn phải vào được. Flutter giữ cùng quy tắc trong
 * `CredentialFormat`.
 */
const ACCENTED = /[\u00C0-\u024F\u0300-\u036F\u1E00-\u1EFF]/;

const newPassword = z
  .string()
  .min(PASSWORD_MIN_LENGTH, `Mật khẩu phải có ít nhất ${PASSWORD_MIN_LENGTH} ký tự.`)
  .refine((value) => !ACCENTED.test(value), 'Mật khẩu đang có dấu, hãy tắt bộ gõ tiếng Việt.');

const required = (message) => z.string().trim().min(1, message);

/**
 * Đăng nhập chỉ nhận chuỗi.
 *
 * Truy vấn SQL dựng từ giá trị không phải chuỗi có thể khác nghĩa hẳn: một mảng hay
 * object ở chỗ `username` được trải thành nhiều giá trị trong câu lệnh. Chốt kiểu ở
 * đây chặn cả họ payload đó trước khi chạm tới cơ sở dữ liệu.
 */
export const loginBody = z.object({
  username: z.string().trim().min(1, 'Vui lòng nhập tên đăng nhập.'),
  password: z.string().min(1, 'Vui lòng nhập mật khẩu.'),
});

/**
 * Email khôi phục mật khẩu phải là **một** địa chỉ hợp lệ.
 *
 * `z.email()` từ chối mảng, object và chuỗi sai định dạng. Đây là lớp chặn thứ
 * nhất của lỗ hổng gửi token cho địa chỉ do người gửi tự chọn; lớp thứ hai là
 * service luôn gửi tới `user.Email` đọc từ database.
 */
export const forgotPasswordBody = z.object({
  // Cắt khoảng trắng **trước** khi kiểm tra định dạng: thứ tự ngược lại sẽ từ
  // chối địa chỉ hợp lệ mà người dùng dán kèm dấu cách.
  email: z.string().trim().toLowerCase().pipe(z.email('Email không hợp lệ.')),
});

/**
 * Đăng ký: mọi trường là chuỗi — cùng lý do với [loginBody], `username` hay
 * `email` dạng mảng, object không được chạm tới truy vấn kiểm tra trùng.
 * Email về chữ thường như model lưu, để kiểm tra trùng không lọt chữ hoa.
 */
export const registerBody = z.object({
  username: required('Vui lòng nhập tên đăng nhập.')
    .regex(/^[A-Za-z0-9._]*$/, 'Tên đăng nhập chỉ dùng chữ không dấu, số, dấu chấm và gạch dưới.'),
  hoTen: required('Vui lòng nhập họ tên.'),
  email: z.string().trim().toLowerCase().pipe(z.email('Email không hợp lệ.')),
  password: newPassword,
  trinhDo: jlptLevel.optional(),
});

/** Hỏi trước tên đăng nhập và email còn trống không; cùng luật với [registerBody]. */
export const registrationCheckBody = registerBody.pick({ username: true, email: true });

/** Refresh token là chuỗi ngẫu nhiên base64url; mảng hay object toán tử bị chặn ở đây. */
const refreshToken = z.string().min(1, 'Thiếu refresh token.').max(200);

export const refreshBody = z.object({ refreshToken });

/** ID token của Google là JWT khoảng 1–2 nghìn ký tự. */
const googleIdToken = z.string().min(1, 'Thiếu xác nhận của Google.').max(8192);

/**
 * Đăng nhập bằng Google. Lần gọi đầu chỉ có `idToken`; server trả lời còn thiếu gì
 * (trình độ của người mới, mật khẩu của tài khoản cũ trùng email) thì app gọi lại kèm nó.
 */
export const googleLoginBody = z.object({
  idToken: googleIdToken,
  trinhDo: jlptLevel.optional(),
  password: z.string().min(1, 'Vui lòng nhập mật khẩu.').optional(),
});

/**
 * Xoá tài khoản của chính mình: xác nhận lại dù phiên đăng nhập còn hạn, bằng mật khẩu
 * hoặc bằng Google khi tài khoản không có mật khẩu.
 */
export const deleteSelfBody = z
  .object({ password: z.string().min(1, 'Vui lòng nhập mật khẩu.'), idToken: googleIdToken })
  .partial()
  .refine((body) => body.password || body.idToken, { message: 'Vui lòng nhập mật khẩu.', path: ['password'] });

/** Đăng xuất không bắt buộc refresh token: client chỉ còn access token vẫn đăng xuất được. */
export const logoutBody = z.object({ refreshToken: refreshToken.optional() });

export const resetPasswordBody = z.object({
  token: z.string().min(1, 'Thiếu token đặt lại mật khẩu.'),
  newPassword,
});

export const changePasswordParams = z.object({ id: recordId });

/**
 * `oldPassword` không bắt buộc ở tầng schema vì admin đổi mật khẩu tài khoản
 * khác không cần nó. Rule "người dùng tự đổi thì phải có mật khẩu cũ" là rule
 * nghiệp vụ và nằm ở service.
 */
export const changePasswordBody = z.object({
  oldPassword: z.string().min(1).optional(),
  newPassword,
});

/** Khớp các ENUM của bảng `users` trong `db/schema.sql`. */
export const USER_ROLES = ['user', 'admin'];
export const USER_STATUSES = ['active', 'inactive', 'locked', 'banned'];
export const GENDERS = ['Nam', 'Nữ', 'Khác'];

const nonEmpty = (schema) => schema.refine((changes) => Object.keys(changes).length > 0, 'Không có gì để cập nhật.');
const optionalText = (max) => z.string().trim().max(max);

export const idParams = z.object({ id: recordId });

export const avatarParams = z.object({ userID: recordId });

/**
 * Một ngày trên lịch, không phải một thời điểm. App gửi nửa đêm theo giờ máy người dùng mà
 * không kèm múi giờ; đọc nó như một thời điểm thì máy chủ chạy giờ Việt Nam lưu lùi một ngày.
 */
const calendarDay = z.string().transform((value) => value.slice(0, 10)).pipe(z.iso.date('Ngày không hợp lệ.'))
  .transform((day) => new Date(`${day}T00:00:00Z`));

/**
 * Tên trường giữ như Flutter đang gửi (`hoTen`, `trinhDo`...); service đổi sang
 * tên field tiếng Việt của model. Vai trò, trạng thái, mật khẩu, ảnh không sửa
 * được ở đây — trường lạ bị bỏ.
 */
export const updateProfileBody = nonEmpty(
  z
    .object({
      hoTen: required('Vui lòng nhập họ tên.').max(100),
      email: z.string().trim().toLowerCase().pipe(z.email('Email không hợp lệ.')),
      trinhDo: jlptLevel,
      soDienThoai: optionalText(20),
      diaChi: optionalText(200),
      gioiTinh: z.enum(GENDERS),
      ngaySinh: calendarDay,
    })
    .partial(),
);

export const adminListQuery = paginationQuery.extend({
  search: optionalQuery(z.string().trim().min(1).max(100)),
  role: optionalQuery(z.enum(USER_ROLES)),
  status: optionalQuery(z.enum(USER_STATUSES)),
  trinhDo: optionalQuery(jlptLevel),
});

export const adminUpdateBody = nonEmpty(
  z
    .object({
      hoTen: required('Vui lòng nhập họ tên.').max(100),
      email: z.string().trim().toLowerCase().pipe(z.email('Email không hợp lệ.')),
      trinhDo: jlptLevel,
      vaiTro: z.enum(USER_ROLES),
      trangThai: z.enum(USER_STATUSES),
      soDienThoai: optionalText(20),
      diaChi: optionalText(200),
    })
    .partial(),
);
