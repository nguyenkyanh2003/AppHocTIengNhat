import { readFile } from 'node:fs/promises';

const SCHEMA_FILE = new URL('../../../db/schema.sql', import.meta.url);

/** Các câu lệnh trong `db/schema.sql`, bỏ dòng chú thích. */
export const schemaStatements = async () => {
  const text = await readFile(SCHEMA_FILE, 'utf8');
  return text
    .split('\n')
    .filter((line) => !line.trimStart().startsWith('--'))
    .join('\n')
    .split(/;\s*$/m)
    .map((statement) => statement.trim())
    .filter(Boolean);
};

/** Tạo mọi bảng trong một cơ sở dữ liệu còn trống. */
export const loadSchema = async (db) => {
  for (const statement of await schemaStatements()) await db.raw(statement);
};
