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

    /** Cột của bảng được ghép vào câu truy vấn khác, đặt tên riêng theo [prefix]; không nêu tên là mọi cột. */
    refColumns(prefix, names) {
      return (names ? ['_id', ...names] : Object.keys(specs)).map((field) => `${column(field)} as ${prefix}__${specOf(field).column}`);
    },

    /** Bản ghi được ghép theo [prefix], `null` khi không có bản ghi nào khớp. */
    refFrom(row, prefix) {
      const id = `${prefix}__id`;
      if (!Object.hasOwn(row, id)) throw new RangeError(`Câu truy vấn chưa lấy cột của "${prefix}" (refColumns).`);
      if (row[id] === null) return null;
      const own = Object.entries(row).filter(([key]) => key.startsWith(`${prefix}__`));
      return this.fromRow(Object.fromEntries(own.map(([key, value]) => [key.slice(prefix.length + 2), value])));
    },

    /**
     * Điều kiện lọc bằng tên trường, dùng với `query.where(...)`: mảng là "một trong",
     * `null` là "đang trống", `undefined` là không lọc. Ba khoá dành riêng: `search` là
     * chuỗi phải có trong một trường của [searched], `onlyIds` và `excludeIds` giới hạn theo mã.
     */
    matching({ search, onlyIds, excludeIds, ...filter }, searched = []) {
      return (query) => {
        for (const [field, value] of Object.entries(filter)) {
          if (value === undefined) continue;
          if (value === null) query.whereNull(column(field));
          else if (Array.isArray(value)) query.whereIn(column(field), value);
          else query.where(column(field), value);
        }
        if (onlyIds) query.whereIn(column('_id'), onlyIds);
        if (excludeIds) query.whereNotIn(column('_id'), excludeIds);
        if (search) query.where(this.containing(searched, search));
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

/** Thứ tự N5 → N1 (đúng thứ tự khai báo ENUM), mục chưa gán cấp xếp cuối. Dùng với `orderByRaw`. */
export const easiestFirst = (table) => [`${table.column('level')} IS NULL, ${table.column('level')}`];

/** `%`, `_` và `\` người dùng gõ là chữ thường, không phải ký tự đại diện của LIKE. */
export const likePattern = (text) => `%${text.replace(/[\\%_]/g, '\\$&')}%`;
