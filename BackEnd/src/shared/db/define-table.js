import { newId } from './new-id.js';

/**
 * Khai báo một bảng: tên trường mà API và service dùng ↔ cột trong MySQL.
 *
 * Đây là chỗ duy nhất biết hai tên khác nhau (`TenDangNhap` là cột `username`), nên
 * repository viết theo tên trường, còn SQL chạy theo tên cột. Hỏi một trường không khai
 * báo thì ném lỗi ngay: truy vấn nhắm trường không tồn tại không được im lặng trả rỗng.
 */
const asSpec = (spec) => (typeof spec === 'string' ? { column: spec } : spec);

/** Cột cho phép NULL mà khi trống thì bỏ hẳn khỏi kết quả, thay vì trả `null`. */
export const optional = (spec) => ({ ...asSpec(spec), optional: true });

/** MySQL lưu đúng/sai bằng 0/1. */
export const bool = (column) => ({ column, read: Boolean });

/** Cột JSON. [fallback] là giá trị ghi khi bản ghi mới không có trường này. */
export const json = (column, fallback) => ({ column, write: JSON.stringify, fallback });

/** Danh sách nhỏ chỉ để hiển thị, trống thì là mảng rỗng. */
export const jsonList = (column) => json(column, []);

const TIMESTAMPS = Object.freeze({ createdAt: 'created_at', updatedAt: 'updated_at' });

export const defineTable = (name, fields, { timestamps = true } = {}) => {
  const specs = Object.fromEntries(
    Object.entries({ _id: 'id', ...fields, ...(timestamps && TIMESTAMPS) }).map(([field, spec]) => [field, asSpec(spec)]),
  );

  const specOf = (field) => {
    if (!Object.hasOwn(specs, field)) throw new RangeError(`Bảng ${name} không có trường "${field}".`);
    return specs[field];
  };

  const column = (field) => `${name}.${specOf(field).column}`;

  /** Đổi các trường sang cột để ghi; trường `undefined` là không đụng tới. */
  const toRow = (doc) => {
    const row = {};
    for (const [field, value] of Object.entries(doc)) {
      if (value === undefined) continue;
      const { column: target, write } = specOf(field);
      row[target] = value === null || !write ? value : write(value);
    }
    return row;
  };

  const withDefaults = (doc, now) => {
    const defaults = { _id: newId(now.getTime()), ...(timestamps && { createdAt: now, updatedAt: now }) };
    for (const [field, { fallback }] of Object.entries(specs)) {
      if (fallback !== undefined) defaults[field] = fallback;
    }
    const given = Object.fromEntries(Object.entries(doc).filter(([, value]) => value !== undefined));
    return { ...defaults, ...given };
  };

  return {
    name,
    column,
    toRow,
    has: (field) => Object.hasOwn(specs, field),

    /** Cột cần đọc: mọi cột, hoặc `_id` cùng các trường nêu tên. */
    columns(names) {
      return (names ? ['_id', ...names] : Object.keys(specs)).map(column);
    },

    /** Một dòng MySQL thành bản ghi theo tên trường; cột không đọc thì không có trường. */
    fromRow(row) {
      if (!row) return null;
      const doc = {};
      for (const [field, { column: source, read, optional: skipsNull }] of Object.entries(specs)) {
        const value = row[source];
        if (value === undefined || (value === null && skipsNull)) continue;
        doc[field] = value === null || !read ? value : read(value);
      }
      return doc;
    },

    /** Dòng để `UPDATE`, kèm giờ sửa. */
    changes(set, now = new Date()) {
      return toRow(timestamps ? { ...set, updatedAt: now } : set);
    },

    /** Dòng để `INSERT`, kèm mã, giờ tạo và giá trị mặc định của cột JSON. */
    newRow(doc, now = new Date()) {
      return toRow(withDefaults(doc, now));
    },

    /**
     * Điều kiện lọc bằng tên trường, dùng với `query.where(...)`: mảng là "một trong",
     * `null` là "đang trống", `undefined` là không lọc.
     */
    matching(filter) {
      return (query) => {
        for (const [field, value] of Object.entries(filter)) {
          if (value === undefined) continue;
          if (value === null) query.whereNull(column(field));
          else if (Array.isArray(value)) query.whereIn(column(field), value);
          else query.where(column(field), value);
        }
      };
    },

    /** Một trong các trường chứa nguyên văn [text], không phân biệt hoa thường. */
    containing(names, text) {
      const pattern = likePattern(text);
      return (query) => {
        for (const field of names) {
          if (specOf(field).write) query.orWhereRaw("JSON_SEARCH(LOWER(??), 'one', LOWER(?)) IS NOT NULL", [column(field), pattern]);
          else query.orWhereRaw('LOWER(??) LIKE LOWER(?)', [column(field), pattern]);
        }
      };
    },
  };
};

/** `%`, `_` và `\` người dùng gõ là chữ thường, không phải ký tự đại diện của LIKE. */
export const likePattern = (text) => `%${text.replace(/[\\%_]/g, '\\$&')}%`;
