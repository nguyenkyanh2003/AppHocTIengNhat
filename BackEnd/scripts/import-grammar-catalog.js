import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import mongoose from 'mongoose';

import Grammar from '../model/Grammar.js';
import Lesson from '../model/Lesson.js';
import { applyPlan, planUpserts, printPlan } from './content-upsert.js';
import { LEVELS, grammarKey, planGrammarRenames, planLessonGrammar } from './grammar-catalog.js';

/**
 * Nạp kho ngữ pháp N5–N3 (`data/content/grammar-n5.json`, `grammar-n4.json`,
 * `grammar-n3.json`) và gắn ngữ pháp vào bài học theo lời thoại video (xem
 * `grammar-catalog.js`).
 *
 *   node scripts/import-grammar-catalog.js                         # chỉ đọc: in kế hoạch
 *   node scripts/import-grammar-catalog.js --apply                 # ghi
 *   node scripts/import-grammar-catalog.js --apply --relink=N3     # xếp lại ngữ pháp của bài N3
 *
 * Mẫu còn mang tên cũ được đổi tên trước (`planGrammarRenames`), nếu không thì
 * nạp kho sẽ tạo thêm bản thứ hai của cùng mẫu đó.
 *
 * Mẫu đã có (cùng cấp và tiêu đề) giữ nguyên; bài đã có ngữ pháp không bị gắn
 * lại, trừ bài thuộc cấp ghi trong `--relink` (vd bài N3 trước kia chỉ gắn được
 * mẫu N5–N4 vì kho chưa có N3).
 */

const readGrammar = async (file) => JSON.parse(await readFile(new URL(`../data/content/${file}`, import.meta.url), 'utf8'));

const run = async () => {
  const flags = process.argv.slice(2);
  const unknown = flags.filter((flag) => flag !== '--apply' && !flag.startsWith('--relink='));
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  const apply = flags.includes('--apply');
  const relinkLevels = flags
    .filter((flag) => flag.startsWith('--relink='))
    .flatMap((flag) => flag.slice('--relink='.length).split(','))
    .map((level) => level.trim().toUpperCase())
    .filter(Boolean);
  const badLevel = relinkLevels.find((level) => !LEVELS.includes(level));
  if (badLevel) throw new Error(`Cấp không hợp lệ trong --relink: ${badLevel}`);

  const rows = [
    ...(await readGrammar('grammar-n5.json')),
    ...(await readGrammar('grammar-n4.json')),
    ...(await readGrammar('grammar-n3.json')),
  ];
  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name}`);

  try {
    const stored = await Grammar.find().lean();
    const renames = planGrammarRenames(stored);
    console.log(`\n✏️  Đổi tên ${renames.length} mẫu${apply ? '' : ' (chưa ghi)'}`);
    for (const { id, from, to } of renames) {
      console.log(`   • ${from} → ${grammarKey(to)}`);
      if (apply) await Grammar.updateOne({ _id: id }, { $set: to }, { runValidators: true });
    }
    const renamed = new Map(renames.map(({ id, to }) => [String(id), to]));
    const existing = stored.map((grammar) => ({ ...grammar, ...renamed.get(String(grammar._id)) }));

    const plan = planUpserts({ rows, existing, keyOf: grammarKey });
    printPlan('Ngữ pháp', { ...plan, update: [] }, { dryRun: !apply });
    if (apply) await applyPlan({ model: Grammar, plan: { ...plan, update: [] }, overwrite: false });

    // Gắn vào bài học dựa trên kho sau khi nhập (chỉ đọc thì dùng kho giả định).
    const grammars = apply
      ? await Grammar.find().select('title level lesson_id').lean()
      : [...existing, ...plan.create.map((row, i) => ({ ...row, _id: `new-${i}` }))];
    const lessons = await Lesson.find().select('title level order grammars videos.kind videos.transcript.speaker_ja videos.transcript.text_ja dialogue.text_ja').lean();
    const links = planLessonGrammar({ lessons, grammars, relinkLevels });
    const byId = new Map(grammars.map((grammar) => [String(grammar._id), grammar.title]));
    console.log(`\n🔗 Gắn ngữ pháp cho ${links.lessons.length}/${lessons.length} bài, đặt bài gốc cho ${links.grammarLessons.length} mẫu`);
    const relinked = links.lessons.filter((lesson) => lesson.relinked);
    if (relinkLevels.length > 0) console.log(`   (xếp lại ${relinked.length} bài cấp ${relinkLevels.join(', ')})`);
    const shown = [...relinked, ...links.lessons.filter((lesson) => !lesson.relinked)];
    for (const lesson of shown.slice(0, Math.max(6, relinked.length))) {
      console.log(`   • ${lesson.title}: ${lesson.grammarIds.map((id) => byId.get(String(id))).join(' | ')}`);
    }

    if (!apply) {
      console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
      return true;
    }
    for (const { id, grammarIds, relinked: replace } of links.lessons) {
      const filter = replace ? { _id: id } : { _id: id, $or: [{ grammars: { $exists: false } }, { grammars: { $size: 0 } }] };
      await Lesson.updateOne(filter, { $set: { grammars: grammarIds } });
    }
    for (const { id, lessonId } of links.grammarLessons) {
      await Grammar.updateOne({ _id: id, lesson_id: null }, { $set: { lesson_id: lessonId } });
    }
    console.log(`\n🔧 Kho có ${await Grammar.countDocuments()} mẫu ngữ pháp`);
    return true;
  } finally {
    await mongoose.disconnect();
  }
};

run()
  .then((ok) => process.exit(ok ? 0 : 1))
  .catch((error) => {
    console.error('❌', error.message);
    process.exit(1);
  });
