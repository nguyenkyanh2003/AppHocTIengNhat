import { mkdir, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

import {
  exerciseResults, exercises, grammars, kanjis, lessonProgress, lessons, vocabularies,
} from '../src/shared/db/tables.js';
import { unitOfWork } from '../src/shared/db/unit-of-work.js';
import { readAll, saveLessonLinks, tableStore } from './content-store.js';
import { runScript } from './run-script.js';
import { SITUATIONAL_LESSONS } from './situational-lessons.js';

/**
 * Nạp 40 bài học theo tình huống cùng từ vựng của bài.
 *
 *   node scripts/seed-situational-lessons.js             # tạo bài mới, cập nhật bài đã có
 *   node scripts/seed-situational-lessons.js --replace   # gỡ thêm mọi bài không thuộc bộ này
 *   thêm --dry-run để xem trước mà không ghi
 */
const dryRun = process.argv.includes('--dry-run');
const replace = process.argv.includes('--replace');
const BACKUP_DIR = new URL('../backups/', import.meta.url);

const wordKey = ({ word, hiragana }) => `${word}|${hiragana}`;

/**
 * Bài trong bộ là toàn bộ nội dung của bài đó: thiếu `dialogue` nghĩa là bài
 * không có hội thoại soạn sẵn (bài có video dùng kịch bản video), nên phải ghi
 * mảng rỗng, không thì hội thoại cũ sẽ còn nằm lại.
 */
const saveLesson = async ({ vocabularies: _words, dialogue = [], ...rest }, existingId) => {
  const store = tableStore(lessons);
  const doc = { ...rest, dialogue };
  if (existingId) await store.updateById({ id: existingId, set: doc });
  else await store.create(doc);
  return (await readAll(lessons, { where: { title: doc.title }, fields: ['title'] }))[0]._id;
};

/**
 * Mã của các từ trong bài, tạo từ còn thiếu.
 *
 * Từ đã có (ví dụ đã nhập từ bộ N5 trước đó) **không** bị đổi `lesson`: đổi sẽ
 * cướp từ khỏi bài học đang sở hữu nó và làm hỏng tiến độ/thống kê của bài đó.
 * Liên kết với bài chủ đề đi qua bảng `lesson_vocabularies`.
 *
 * Từ có `link` (cùng một từ giáo trình, chỉ khác chú thích) được tìm theo khoá
 * giáo trình, để bài trỏ tới bản đó thay vì sinh lại bản sao đã gộp.
 */
const saveWords = async (lesson, lessonId, idOfWord) => {
  const missing = lesson.vocabularies.filter((row) => !idOfWord.has(wordKey(row.link ?? row)));
  for (const row of missing) {
    const { word, hiragana } = row.link ?? row;
    const created = vocabularies.newRow({ word, hiragana, meaning: row.meaning, lesson: lessonId, level: lesson.level });
    await unitOfWork.run(({ session }) => session(vocabularies.name).insert(created));
    idOfWord.set(wordKey({ word, hiragana }), created.id);
  }
  return lesson.vocabularies.map((row) => idOfWord.get(wordKey(row.link ?? row)));
};

/**
 * Gỡ mọi bài học không thuộc bộ chủ đề, cùng dữ liệu chỉ có nghĩa khi bài còn.
 *
 * Bài tập, kết quả làm bài và tiến độ học của bài bị gỡ cũng bị xoá. Từ vựng,
 * kanji, ngữ pháp chỉ bị gỡ liên kết: chúng là nội dung dùng được ở chỗ khác
 * (SRS, tra từ), không thuộc riêng bài nào.
 *
 * Mọi bản ghi sắp xoá hoặc sửa được ghi ra file JSON trước khi ghi DB, nên có
 * thể khôi phục bằng tay.
 */
const replaceStaleLessons = async () => {
  const keepTitles = new Set(SITUATIONAL_LESSONS.map((lesson) => lesson.title));
  const stale = (await readAll(lessons)).filter((lesson) => !keepTitles.has(lesson.title));

  console.log('\n🧹 Dọn bài học không thuộc bộ chủ đề:');
  if (stale.length === 0) {
    console.log('   Không có bài nào cần dọn.');
    return;
  }

  const lessonIds = stale.map((lesson) => lesson._id);
  const staleExercises = await readAll(exercises, { where: { lesson_id: lessonIds } });
  const removed = {
    lessons: stale,
    exercises: staleExercises,
    exerciseResults: await readAll(exerciseResults, { where: { exercise_id: staleExercises.map((exercise) => exercise._id) } }),
    lessonProgresses: await readAll(lessonProgress, { where: { lesson: lessonIds } }),
  };
  const unlinked = {
    vocabularies: await readAll(vocabularies, { where: { lesson: lessonIds }, fields: ['lesson'] }),
    kanjis: await readAll(kanjis, { where: { lessonId: lessonIds }, fields: ['lessonId'] }),
    grammars: await readAll(grammars, { where: { lesson_id: lessonIds }, fields: ['lesson_id'] }),
  };

  for (const lesson of stale) console.log(`   ✖ ${lesson.level} ${lesson.title}`);
  console.log(
    `   Xoá: ${stale.length} bài học, ${staleExercises.length} bài tập, ` +
      `${removed.exerciseResults.length} kết quả làm bài, ${removed.lessonProgresses.length} tiến độ học`,
  );
  console.log(
    `   Gỡ liên kết, giữ nội dung: ${unlinked.vocabularies.length} từ vựng, ` +
      `${unlinked.kanjis.length} kanji, ${unlinked.grammars.length} ngữ pháp`,
  );
  if (dryRun) return;

  await mkdir(BACKUP_DIR, { recursive: true });
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const backupFile = new URL(`lessons-${stamp}.json`, BACKUP_DIR);
  await writeFile(backupFile, JSON.stringify({ ...removed, ...unlinked }, null, 2), 'utf8');
  console.log(`   💾 Sao lưu: ${fileURLToPath(backupFile)}`);

  // Từ lá lên gốc, đúng thứ tự khoá ngoại đòi; hỏng giữa chừng thì không mất gì.
  await unitOfWork.run(async ({ session }) => {
    await session(exerciseResults.name).whereIn('exercise_id', staleExercises.map((exercise) => exercise._id)).delete();
    await session(exercises.name).whereIn('lesson_id', lessonIds).delete();
    for (const table of [vocabularies, kanjis, grammars]) {
      await session(table.name).whereIn('lesson_id', lessonIds).update({ lesson_id: null });
    }
    await session(lessons.name).whereIn('id', lessonIds).delete();
  });
};

const run = async () => {
  if (dryRun) console.log('🔍 --dry-run: không ghi gì.');
  const idOfLesson = new Map((await readAll(lessons, { fields: ['title'] })).map((lesson) => [lesson.title, lesson._id]));
  const idOfWord = new Map((await readAll(vocabularies, { fields: ['word', 'hiragana'] })).map((word) => [wordKey(word), word._id]));
  const report = { lessonsCreated: 0, lessonsUpdated: 0, wordsCreated: 0, wordsReused: 0 };

  for (const lesson of SITUATIONAL_LESSONS) {
    const existingId = idOfLesson.get(lesson.title);
    const missing = lesson.vocabularies.filter((row) => !idOfWord.has(wordKey(row.link ?? row))).length;
    report[existingId ? 'lessonsUpdated' : 'lessonsCreated'] += 1;
    report.wordsCreated += missing;
    report.wordsReused += lesson.vocabularies.length - missing;
    console.log(
      `${existingId ? '♻️ ' : '➕'} ${lesson.level} ${lesson.title} — ` +
        `${lesson.dialogue?.length ?? 0} lượt thoại, ${lesson.vocabularies.length} từ vựng`,
    );
    if (dryRun) continue;

    const id = await saveLesson(lesson, existingId);
    await saveLessonLinks({ kind: 'vocabulary', lessonId: id, ids: await saveWords(lesson, id, idOfWord) });
  }

  console.log('\n📊 Bộ bài chủ đề:');
  console.log(`   Bài học: tạo mới ${report.lessonsCreated}, cập nhật ${report.lessonsUpdated}`);
  console.log(`   Từ vựng: tạo mới ${report.wordsCreated}, dùng lại từ đã có ${report.wordsReused}`);

  // Dọn sau khi bộ mới đã nằm trong DB: nếu ghi lỗi giữa chừng thì chưa có bài cũ nào bị xoá.
  if (replace) await replaceStaleLessons();
};

await runScript(run);
