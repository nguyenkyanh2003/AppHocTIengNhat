import { readFileSync } from 'node:fs';

/** Đọc `db/schema.sql` để test đối chiếu mà không cần MySQL. Git trên Windows đổi xuống dòng thành CRLF, nên đưa về LF. */
export const schemaSql = readFileSync(new URL('../db/schema.sql', import.meta.url), 'utf8').replaceAll('\r\n', '\n');

const parseColumn = ([, name, type, rest]) => {
  const [, size] = /^(?:VAR)?CHAR\((\d+)\)$/.exec(type) ?? [];
  return [name, {
    type,
    required: /\bNOT NULL\b|\bPRIMARY KEY\b/.test(rest) && !/\bDEFAULT\b/.test(rest),
    nullable: !/\bNOT NULL\b|\bPRIMARY KEY\b/.test(rest),
    values: type.startsWith('ENUM') ? [...type.matchAll(/'([^']*)'/g)].map(([, value]) => value) : null,
    size: size ? Number(size) : null,
    defaultValue: /\bDEFAULT ('[^']*'|\S+)/.exec(rest)?.[1].replace(/,$/, '').replace(/^'|'$/g, ''),
  }];
};

/** `{ tên bảng: { tên cột: { type, required, values, size, defaultValue } } }`, bỏ cột MySQL tự tính (`AS (…) VIRTUAL`). */
export const schemaColumns = Object.fromEntries(
  [...schemaSql.matchAll(/CREATE TABLE (\w+) \(\n([\s\S]*?)\n\) DEFAULT/g)].map(([, table, body]) => [
    table,
    Object.fromEntries([...body.matchAll(/^ {2}`?([a-z_]+)`? +(ENUM\([^)]*\)|[A-Z]+(?:\([\d,]+\))?)(.*)$/gm)].filter(([, , , rest]) => !rest.startsWith(' AS (')).map(parseColumn)),
  ]),
);

/**
 * Những chỗ MySQL sẽ từ chối khi ghi [doc] vào [table]: thiếu cột bắt buộc, giá trị ngoài
 * ENUM, chữ dài quá cột. Mảng rỗng là ghi được. Khoá ngoại không kiểm ở đây.
 */
export const problemsWriting = (table, doc) => {
  const columns = schemaColumns[table.name];
  const row = table.newRow(doc);
  const missing = Object.keys(columns)
    .filter((name) => columns[name].required && (row[name] === undefined || row[name] === null))
    .map((name) => `thiếu ${name}`);
  const wrong = Object.entries(row).flatMap(([name, value]) => {
    const { values, size, nullable } = columns[name];
    if (value === null) return nullable ? [] : [`${name} không được trống`];
    if (values && !values.includes(value)) return [`${name} = "${value}" không có trong ENUM`];
    if (size && [...String(value)].length > size) return [`${name} dài quá ${size} ký tự`];
    return [];
  });
  return [...new Set([...missing, ...wrong])];
};
