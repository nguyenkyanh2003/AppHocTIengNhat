import { readFile } from 'node:fs/promises';

import { grammarRepository } from '../src/modules/grammar/grammar.repository.js';
import { grammars as grammarTable, lessonVideos } from '../src/shared/db/tables.js';
import { countAll, readAll, readLessons, saveLessonLinks } from './content-store.js';
import { applyPlan, planUpserts, printPlan } from './content-upsert.js';
import { LEVELS, grammarKey, planGrammarRenames, planLessonGrammar } from './grammar-catalog.js';
import { runScript } from './run-script.js';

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

/** Bài học kèm lời thoại soạn sẵn và lời thoại của từng video: nơi tìm mẫu câu. */
const readLessonsWithScripts = async () => {
  const videos = (await readAll(lessonVideos)).sort((a, b) => a.position - b.position);
  const videosOf = Map.groupBy(videos, (video) => video.lesson);
  return (await readLessons()).map((lesson) => ({ ...lesson, videos: videosOf.get(lesson._id) ?? [] }));
};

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

  const stored = await readAll(grammarTable);
  const renames = planGrammarRenames(stored);
  console.log(`\n✏️  Đổi tên ${renames.length} mẫu${apply ? '' : ' (chưa ghi)'}`);
  for (const { id, from, to } of renames) {
    console.log(`   • ${from} → ${grammarKey(to)}`);
    if (apply) await grammarRepository.updateById({ id, set: to });
  }
  const renamed = new Map(renames.map(({ id, to }) => [String(id), to]));
  const existing = stored.map((grammar) => ({ ...grammar, ...renamed.get(String(grammar._id)) }));

  const plan = planUpserts({ rows, existing, keyOf: grammarKey });
  printPlan('Ngữ pháp', { ...plan, update: [] }, { dryRun: !apply });
  if (apply) await applyPlan({ store: grammarRepository, plan: { ...plan, update: [] }, overwrite: false });

  // Gắn vào bài học dựa trên kho sau khi nhập (chỉ đọc thì dùng kho giả định).
  const grammars = apply
    ? await readAll(grammarTable, { fields: ['title', 'level', 'lesson_id'] })
    : [...existing, ...plan.create.map((row, i) => ({ ...row, _id: `new-${i}` }))];
  const lessons = await readLessonsWithScripts();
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
    return;
  }
  for (const { id, grammarIds } of links.lessons) await saveLessonLinks({ kind: 'grammar', lessonId: id, ids: grammarIds });
  for (const { id, lessonId } of links.grammarLessons) await grammarRepository.updateById({ id, set: { lesson_id: lessonId } });
  console.log(`\n🔧 Kho có ${await countAll(grammarTable)} mẫu ngữ pháp`);
};

await runScript(run);
