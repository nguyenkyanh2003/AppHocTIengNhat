import fs from 'node:fs/promises';


import {
  planTagUpdate,
  reviewTagRows,
  tagKey,
} from '../src/modules/vocabulary/vocabulary-tags.review.js';
import { database } from '../src/shared/db/database.js';
import { vocabularies } from '../src/shared/db/tables.js';
import { readAll } from './content-store.js';
import { runScript } from './run-script.js';

const DEFAULT_FILE = 'data/vocabulary-tags.json';
const LOG_LIMIT = 30;

const parseArgs = (argv) => {
  const args = { file: DEFAULT_FILE, dryRun: false, overwrite: false };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    if (flag === '--dry-run') args.dryRun = true;
    else if (flag === '--overwrite') args.overwrite = true;
    else if (flag === '--file') args.file = argv[(index += 1)];
    else throw new Error(`Cờ không nhận ra: ${flag}`);
  }
  return args;
};

const printSample = (title, items, format) => {
  if (items.length === 0) return;
  console.log(`\n${title} (${items.length}):`);
  items.slice(0, LOG_LIMIT).forEach((item) => console.log(`  ${format(item)}`));
  if (items.length > LOG_LIMIT) console.log(`  ... và ${items.length - LOG_LIMIT} dòng nữa`);
};

const main = async () => {
  const args = parseArgs(process.argv.slice(2));
  const rows = JSON.parse(await fs.readFile(args.file, 'utf8'));

  const { accepted, errors } = reviewTagRows(rows);
  printSample('Dòng lỗi, bỏ qua', errors, (e) => `dòng ${e.line}: ${e.messages.join(' ')}`);


  const existing = await readAll(vocabularies, {
    fields: ['word', 'hiragana', 'level', 'topic', 'word_type', 'difficulty'],
  });
  const byKey = new Map(existing.map((doc) => [tagKey(doc), doc]));

  const missing = [];
  const mismatched = [];
  const conflicts = [];
  const writes = [];
  let unchanged = 0;

  for (const row of accepted) {
    const doc = byKey.get(tagKey(row));
    if (!doc) {
      missing.push(row);
      continue;
    }

    const plan = planTagUpdate(doc, row, { overwrite: args.overwrite });
    if (plan.levelMismatch) {
      mismatched.push({ row, level: doc.level });
      continue;
    }
    plan.conflicts.forEach((conflict) => conflicts.push({ row, ...conflict }));
    if (Object.keys(plan.set).length === 0) {
      if (plan.conflicts.length === 0) unchanged += 1;
      continue;
    }
    writes.push({ id: doc._id, set: plan.set });
  }

  printSample('Không có trong DB', missing, (r) => `${r.word} (${r.hiragana}) ${r.level}`);
  printSample('Khác cấp độ, không ghi', mismatched, (m) =>
    `${m.row.word} (${m.row.hiragana}): file ${m.row.level}, DB ${m.level}`);
  printSample('Xung đột, không ghi (dùng --overwrite nếu chắc chắn)', conflicts, (c) =>
    `${c.row.word} (${c.row.hiragana}) ${c.field}: DB "${c.current}" ≠ file "${c.incoming}"`);

  if (!args.dryRun) {
    // Nhiều từ nhận cùng một bộ nhãn: mỗi bộ một lệnh thay vì mỗi từ một lệnh.
    for (const group of Map.groupBy(writes, ({ set }) => JSON.stringify(set)).values()) {
      await database.on()(vocabularies.name).whereIn('id', group.map(({ id }) => id)).update(vocabularies.changes(group[0].set));
    }
  }

  const verb = args.dryRun ? 'sẽ cập nhật' : 'đã cập nhật';
  console.log(`\nTổng: ${rows.length} dòng — ${verb} ${writes.length}, không đổi ${unchanged}, ` +
    `xung đột ${conflicts.length}, khác cấp ${mismatched.length}, ` +
    `không có trong DB ${missing.length}, lỗi ${errors.length}.`);
  if (args.dryRun) console.log('(--dry-run: chưa ghi gì)');
};

await runScript(main);
