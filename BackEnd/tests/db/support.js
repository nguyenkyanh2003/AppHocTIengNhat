import { after, before, beforeEach } from 'node:test';

import knex from 'knex';

import env from '../../src/config/env.js';
import { database, knexConfig } from '../../src/shared/db/database.js';
import { loadSchema } from '../../src/shared/db/load-schema.js';
import {
  exerciseAnswers, exerciseQuestions, exercises, grammars, kanjis, lessons, LINK_TABLES, TABLES, users, vocabularies,
} from '../../src/shared/db/tables.js';

if (!env.mysql.database?.endsWith('_test')) {
  throw new Error(`Test này tạo và xoá cơ sở dữ liệu nên chỉ chạy khi tên kết thúc bằng "_test", không phải "${env.mysql.database}".`);
}

/** Mỗi tệp test là một tiến trình và có cơ sở dữ liệu riêng, nên các tệp chạy song song được. */
env.mysql.database = `mixi_${process.pid}_test`;

const db = () => database.on();

const onServer = async (sql) => {
  const server = knex({ ...knexConfig({ ...env.mysql, database: undefined }), pool: { min: 0, max: 1 } });
  try {
    await server.raw(sql, [env.mysql.database]);
  } finally {
    await server.destroy();
  }
};

/** Tạo cơ sở dữ liệu có đủ bảng cho cả tệp, xoá sạch dữ liệu trước từng test. */
export const useDatabase = () => {
  before(async () => {
    await onServer('DROP DATABASE IF EXISTS ??');
    await onServer('CREATE DATABASE ??');
    await loadSchema(db());
  });
  beforeEach(async () => {
    await db().transaction(async (trx) => {
      await trx.raw('SET FOREIGN_KEY_CHECKS = 0');
      for (const { name } of TABLES) await trx(name).delete();
      for (const name of LINK_TABLES) await trx(name).delete();
      await trx.raw('SET FOREIGN_KEY_CHECKS = 1');
    });
  });
  after(async () => {
    await database.close();
    await onServer('DROP DATABASE IF EXISTS ??');
  });
  return db;
};

/** Thêm một bản ghi theo tên trường của API, trả về đúng bản ghi đọc lại. */
export const insert = async (table, doc) => {
  const row = table.newRow(doc);
  await db()(table.name).insert(row);
  return table.fromRow(await db()(table.name).where({ id: row.id }).first());
};

let serial = 0;
const next = () => (serial += 1);

export const makeUser = (over = {}) => {
  const name = `user${next()}`;
  return insert(users, { TenDangNhap: name, HoTen: name, Email: `${name}@x.vn`, MatKhau: 'hash', ...over });
};

export const makeLesson = (over = {}) => insert(lessons, { title: `Bài ${next()}`, level: 'N5', order: 1, ...over });

export const makeWord = (over = {}) => {
  const word = `語${next()}`;
  return insert(vocabularies, { word, hiragana: word, meaning: 'từ', level: 'N5', ...over });
};

export const makeKanji = (over = {}) =>
  insert(kanjis, { character: String.fromCodePoint(0x4e00 + next()), meaning: 'chữ', level: 'N5', ...over });

export const makeGrammar = (over = {}) =>
  insert(grammars, { title: `〜文法${next()}`, structure: 'V', meaning: 'mẫu', level: 'N5', difficulty: 1, ...over });

/** Bài tập có [count] câu, mỗi câu hai đáp án, đáp án đầu đúng. */
export const makeExercise = async ({ count = 2, lesson, ...over } = {}) => {
  const owner = lesson ?? (await makeLesson());
  const exercise = await insert(exercises, {
    lesson_id: owner._id, title: `Bài tập ${next()}`, type: 'Từ vựng', level: 'N5', time_limit: 10, pass_score: 70, ...over,
  });
  const questions = [];
  for (let position = 0; position < count; position += 1) {
    const question = await insert(exerciseQuestions, { exercise: exercise._id, position, content: `Câu ${position + 1}` });
    const answers = [];
    for (const [order, content] of ['đúng', 'sai'].entries()) {
      answers.push(await insert(exerciseAnswers, { question: question._id, position: order, content, is_correct: order === 0 }));
    }
    questions.push({ ...question, answers });
  }
  return { ...exercise, questions };
};
