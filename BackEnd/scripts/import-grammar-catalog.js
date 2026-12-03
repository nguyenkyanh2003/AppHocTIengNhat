import 'dotenv/config';
import { readFile } from 'node:fs/promises';
import mongoose from 'mongoose';

import Grammar from '../model/Grammar.js';
import Lesson from '../model/Lesson.js';
import { applyPlan, planUpserts, printPlan } from './content-upsert.js';
import { grammarKey, planLessonGrammar } from './grammar-catalog.js';

/**
 * Nạp kho ngữ pháp N5–N4 (`data/content/grammar-n5.json`, `grammar-n4.json`) và
 * gắn ngữ pháp vào bài học theo lời thoại video (xem `grammar-catalog.js`).
 *
 *   node scripts/import-grammar-catalog.js           # chỉ đọc: in kế hoạch
 *   node scripts/import-grammar-catalog.js --apply   # ghi
 *
 * Mẫu đã có (cùng cấp và tiêu đề) giữ nguyên; bài đã có ngữ pháp không bị gắn lại.
 */

const readGrammar = async (file) => JSON.parse(await readFile(new URL(`../data/content/${file}`, import.meta.url), 'utf8'));

const run = async () => {
  const unknown = process.argv.slice(2).filter((flag) => flag !== '--apply');
  if (unknown.length > 0) throw new Error(`Cờ không nhận ra: ${unknown.join(', ')}`);
  const apply = process.argv.includes('--apply');

  const rows = [...(await readGrammar('grammar-n5.json')), ...(await readGrammar('grammar-n4.json'))];
  await mongoose.connect(process.env.MONGODB_URI, { dbName: process.env.DB_NAME || 'AppHocTiengNhat' });
  console.log(`✅ Đã kết nối ${mongoose.connection.name}`);

  try {
    const plan = planUpserts({ rows, existing: await Grammar.find().lean(), keyOf: grammarKey });
    printPlan('Ngữ pháp', { ...plan, update: [] }, { dryRun: !apply });
    if (apply) await applyPlan({ model: Grammar, plan: { ...plan, update: [] }, overwrite: false });

    // Gắn vào bài học dựa trên kho sau khi nhập (chỉ đọc thì dùng kho giả định).
    const grammars = apply
      ? await Grammar.find().select('title level lesson_id').lean()
      : [...(await Grammar.find().select('title level lesson_id').lean()), ...plan.create.map((row, i) => ({ ...row, _id: `new-${i}` }))];
    const lessons = await Lesson.find().select('title level order grammars videos.kind videos.transcript.speaker_ja videos.transcript.text_ja dialogue.text_ja').lean();
    const links = planLessonGrammar({ lessons, grammars });
    const byId = new Map(grammars.map((grammar) => [String(grammar._id), grammar.title]));
    console.log(`\n🔗 Gắn ngữ pháp cho ${links.lessons.length}/${lessons.length} bài, đặt bài gốc cho ${links.grammarLessons.length} mẫu`);
    for (const lesson of links.lessons.slice(0, 6)) {
      console.log(`   • ${lesson.title}: ${lesson.grammarIds.map((id) => byId.get(String(id))).join(' | ')}`);
    }

    if (!apply) {
      console.log('\n🔍 Chỉ đọc. Chạy lại với --apply để ghi.');
      return true;
    }
    for (const { id, grammarIds } of links.lessons) {
      await Lesson.updateOne({ _id: id, $or: [{ grammars: { $exists: false } }, { grammars: { $size: 0 } }] }, { $set: { grammars: grammarIds } });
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
