import fs from 'node:fs/promises';
import path from 'node:path';

import { mapHeaders, planWordUpdate, reviewRows } from '../src/modules/vocabulary/vocabulary-import.review.js';
import { parseCsv, parseWorkbook } from '../src/modules/vocabulary/vocabulary-import.file.js';
import { vocabularyRepository } from '../src/modules/vocabulary/vocabulary.repository.js';
import { lessons, vocabularies } from '../src/shared/db/tables.js';
import { countAll, readAll } from './content-store.js';
import { runScript } from './run-script.js';

const LOG_LIMIT_DEFAULT = 50;

const parseArgs = (argv) => {
  const args = { dryRun: false, maxErrors: LOG_LIMIT_DEFAULT };

  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    const next = () => argv[(index += 1)];

    if (flag === '--dry-run') args.dryRun = true;
    else if (flag === '--file') args.file = next();
    else if (flag === '--level') args.level = next();
    else if (flag === '--lesson') args.lesson = next();
    else if (flag === '--max-errors') args.maxErrors = Number(next());
    else if (flag === '--overwrite') args.overwrite = true;
    else if (flag.startsWith('--')) throw new Error(`Cờ không nhận ra: ${flag}`);
  }

  if (!args.file) throw new Error('Thiếu --file <đường dẫn>.');
  return args;
};

const readFile = async (file) => {
  const extension = path.extname(file).toLowerCase();
  if (extension === '.xlsx' || extension === '.xlsm') {
    return parseWorkbook(await fs.readFile(file));
  }
  if (extension === '.csv' || extension === '.tsv' || extension === '.txt') {
    return parseCsv(await fs.readFile(file, 'utf8'));
  }
  throw new Error(`Định dạng không hỗ trợ: ${extension || '(không có đuôi)'}. Dùng .csv hoặc .xlsx.`);
};

const INSERT_BATCH = 250;

const keyOf = ({ word, hiragana }) => `${word}|${hiragana}`;

/**
 * Các trường file **thật sự có**. Ghi `null` đè lên giá trị đã có nghĩa là một file thiếu
 * cột sẽ xoá sạch dữ liệu của lần nhập trước — vd nhập bổ sung cấp độ xong rồi nhập lại
 * file gốc là mất hết Hán-Việt.
 */
const incomingFields = (row, lessonId) => ({
  meaning: row.meaning,
  ...(row.usage_context && { usage_context: row.usage_context }),
  ...(row.level && { level: row.level }),
  ...(row.hanviet && { hanviet: row.hanviet }),
  ...(row.verb_group && { verb_group: row.verb_group }),
  ...(row.lessonTitle && { source_lesson: row.lessonTitle }),
  ...(row.examples.length > 0 && { examples: row.examples }),
  ...(lessonId && { lesson: lessonId }),
});

/**
 * Chia các dòng của file thành từ mới, từ cần sửa, từ không đổi và xung đột.
 *
 * Phân biệt "cập nhật" với "không đổi" để báo cáo nói được sự thật: chạy lại cùng một file
 * mà thấy "đã cập nhật 800 từ" thì không ai biết lần nhập có thật sự lặp lại được không.
 */
const planImport = (rows, existing, { lessonId, overwrite }) => {
  const plan = { created: [], updated: [], unchanged: 0, conflicts: [] };
  for (const row of rows) {
    const incoming = incomingFields(row, lessonId);
    const current = existing.get(keyOf(row));
    if (!current) {
      plan.created.push({ word: row.word, hiragana: row.hiragana, ...incoming });
      continue;
    }
    const { fields, conflicts } = planWordUpdate(current, incoming, { overwrite });
    if (Object.keys(fields).length > 0) plan.updated.push({ id: current._id, fields });
    else if (conflicts.length === 0) plan.unchanged += 1;
    plan.conflicts.push(...conflicts.map((conflict) => ({ line: row.line, word: row.word, ...conflict })));
  }
  return plan;
};

const printErrors = (errors, limit) => {
  console.log(`\n❌ ${errors.length} dòng có lỗi:`);
  for (const error of errors.slice(0, limit)) {
    console.log(`   dòng ${String(error.line).padStart(4)} · ${error.field.padEnd(14)} ${error.message}`);
  }
  if (errors.length > limit) {
    console.log(`   … và ${errors.length - limit} lỗi nữa (tăng --max-errors để xem hết).`);
  }
};

const main = async () => {
  const args = parseArgs(process.argv.slice(2));

  const { headers, rows } = await readFile(args.file);
  if (rows.length === 0) {
    console.log('File không có dòng dữ liệu nào.');
    return;
  }

  const columns = mapHeaders(headers);
  if (columns.missing.length > 0) {
    // Thiếu cột là lỗi của cả file: báo một lần rồi dừng, thay vì in ra hàng
    // trăm dòng lỗi giống hệt nhau.
    console.error(`❌ File thiếu cột bắt buộc: ${columns.missing.join(', ')}.`);
    console.error(`   Header đọc được: ${headers.join(' | ')}`);
    process.exitCode = 1;
    return;
  }

  const { accepted, errors, skipped } = reviewRows(rows, { level: args.level, columns });

  console.log(`📄 ${path.basename(args.file)}`);
  console.log(`   ${rows.length} dòng · ${accepted.length} hợp lệ · ${errors.length} lỗi · ${skipped} dòng trống`);
  if (errors.length > 0) printErrors(errors, args.maxErrors);

  if (args.dryRun) {
    console.log('\n🔍 --dry-run: không ghi gì vào DB.');
    if (accepted.length > 0) {
      console.log('   Ví dụ ba dòng đầu sẽ được ghi:');
      for (const row of accepted.slice(0, 3)) {
        const marks = [row.level, row.hanviet, row.verb_group && `nhóm ${row.verb_group}`]
          .filter(Boolean)
          .join(' · ');
        console.log(`   · ${row.word} (${row.hiragana}) — ${row.meaning}${marks ? `  [${marks}]` : ''}`);
      }
    }
    return;
  }

  if (accepted.length === 0) {
    console.log('\nKhông có dòng nào hợp lệ để ghi.');
    process.exitCode = errors.length > 0 ? 1 : 0;
    return;
  }

  let lessonId = null;
  if (args.lesson) {
    const lesson = (await readAll(lessons, { where: { title: args.lesson }, fields: ['title'] }))[0];
    // Không tự tạo bài học: một lỗi gõ tên sẽ sinh ra bài ma, và từ vựng
    // rơi vào đó thì không ai tìm thấy.
    if (!lesson) throw new Error(`Không tìm thấy bài học có title "${args.lesson}".`);
    lessonId = lesson._id;
  }

  const existing = new Map((await readAll(vocabularies)).map((word) => [keyOf(word), word]));
  const { created, updated, unchanged, conflicts } = planImport(accepted, existing, { lessonId, overwrite: args.overwrite });
  for (let at = 0; at < created.length; at += INSERT_BATCH) {
    await vocabularyRepository.insertMany(created.slice(at, at + INSERT_BATCH));
  }
  for (const { id, fields } of updated) await vocabularyRepository.updateById(id, fields);

  console.log(`\n✅ Ghi xong: ${created.length} thêm mới · ${updated.length} cập nhật · ${unchanged} không đổi`);
  if (conflicts.length > 0) {
    console.log(`\n⚠️  ${conflicts.length} giá trị khác với DB, KHÔNG ghi đè:`);
    for (const conflict of conflicts.slice(0, args.maxErrors)) {
      console.log(`   dòng ${String(conflict.line).padStart(4)} · ${conflict.word} · ${conflict.field}`);
      console.log(`        DB đang có : ${conflict.current}`);
      console.log(`        file muốn  : ${conflict.incoming}`);
    }
    if (conflicts.length > args.maxErrors) {
      console.log(`   … và ${conflicts.length - args.maxErrors} xung đột nữa.`);
    }
    console.log('   Thêm --overwrite nếu muốn file thắng.');
  }
  console.log(`   Tổng số từ trong DB: ${await countAll(vocabularies)}`);

  if (errors.length > 0) process.exitCode = 1;
};

await runScript(main);
