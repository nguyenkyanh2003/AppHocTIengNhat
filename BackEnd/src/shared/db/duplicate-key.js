/** Lỗi MySQL khi một lệnh ghi đụng khoá duy nhất (ER_DUP_ENTRY). */
export const DUPLICATE_KEY = 1062;

/**
 * Nhận ra đúng lỗi trùng khoá để trả 409 kèm lời giải thích, thay vì để nó rơi xuống
 * nhánh 500 kèm chuỗi lỗi thô của MySQL. Truyền [key] để hỏi đúng một khoá: bảng có
 * nhiều khoá duy nhất thì trùng email không được hiểu thành trùng tên đăng nhập.
 */
export const isDuplicateKeyError = (error, key) =>
  error?.errno === DUPLICATE_KEY && (key === undefined || String(error.sqlMessage ?? error.message).includes(key));
