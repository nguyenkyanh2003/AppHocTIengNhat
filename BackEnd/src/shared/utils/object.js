/**
 * Bỏ các khoá mang giá trị `undefined`, giữ nguyên `null`, `0`, `''` và `false`.
 *
 * Trường người dùng không gửi phải bị bỏ hẳn, để không bị hiểu là "đổi thành trống".
 */
export const withoutUndefined = (object) =>
  Object.fromEntries(Object.entries(object).filter(([, value]) => value !== undefined));
