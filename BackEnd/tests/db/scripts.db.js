import assert from 'node:assert/strict';
import test from 'node:test';

import { jlptSectionRepository } from '../../src/modules/jlpt/jlpt-section.repository.js';
import { jlptExams, jlptQuestions, kanjis, lessonVideos } from '../../src/shared/db/tables.js';
import { jlptStore, readAll, saveLessonLinks, saveLessonVideos, tableStore } from '../../scripts/content-store.js';
import { applyPlan, planUpserts } from '../../scripts/content-upsert.js';
import { makeKanji, makeLesson, makeWord, useDatabase } from './support.js';

const db = useDatabase();

const question = (text, over = {}) => ({
  mondai: 1, question_text: text, choices: ['a', 'b', 'c', 'd'], correct_answer: 1, score: 1, explanation: 'vì', ...over,
});

const exam = (over = {}) => ({
  title: 'Đề thử N5', level: 'N5', time_limit: 30, pass_score: 3, total_score: 6, is_published: true, is_active: true,
  sections: {
    moji_goi: [question('một'), question('hai')],
    bunpou: [question('ba')],
    dokkai: [
      { mondai: 4, group_content: 'đoạn 1', questions: [question('bốn'), question('năm')] },
      { mondai: 5, group_content: 'đoạn 2', questions: [question('sáu')] },
    ],
    choukai: [{ mondai: 3, group_audio: '/a.mp3', questions: [question('nghe', { choices: ['x', 'y', 'z'], image: '/a.png' })] }],
  },
  ...over,
});

const storedExams = async () => {
  const rows = await readAll(jlptExams);
  const sections = await jlptSectionRepository.findByExams(rows.map((row) => row._id));
  return rows.map((row) => ({ ...row, sections: sections.get(row._id) }));
};

const importExams = async (rows, overwrite) => {
  const plan = planUpserts({ rows, existing: await storedExams(), keyOf: (row) => row.title });
  await applyPlan({ store: jlptStore, plan, overwrite });
  return plan;
};

test('nạp đề JLPT: chạy lại không đổi gì, --overwrite sửa tại chỗ và giữ mã đề', async () => {
  assert.equal((await importExams([exam()])).create.length, 1);
  const [first] = await storedExams();
  assert.deepEqual((await importExams([exam()])).unchanged, ['Đề thử N5'], 'đọc lại đúng nội dung vừa ghi');

  const shorter = exam({ time_limit: 45 });
  shorter.sections = { ...shorter.sections, dokkai: shorter.sections.dokkai.slice(0, 1) };
  assert.deepEqual((await importExams([shorter], true)).update[0].fields, ['time_limit', 'sections']);

  const [second] = await storedExams();
  assert.equal(second._id, first._id);
  assert.equal(second.time_limit, 45);
  assert.equal(second.sections.dokkai.length, 1);
  assert.equal((await readAll(jlptQuestions)).length, 6, 'câu của nhóm bị bỏ không nằm lại');
});

test('đề có câu hai hoặc năm phương án bị từ chối và không để lại gì', async () => {
  for (const choices of [['a', 'b'], ['a', 'b', 'c', 'd', 'e']]) {
    const bad = exam();
    bad.sections.choukai[0].questions[0].choices = choices;
    await assert.rejects(jlptStore.create(bad), /3 hoặc 4 phương án/);
  }
  assert.equal((await storedExams()).length, 0);
});

test('bảng phẳng: thêm rồi sửa theo mã, trường không gửi giữ nguyên', async () => {
  const store = tableStore(kanjis);
  await store.create({ character: '学', meaning: 'Học', level: 'N5' });
  const [saved] = await readAll(kanjis, { where: { character: ['学'] }, fields: ['character'] });
  await store.updateById({ id: saved._id, set: { meaning: 'Học tập' } });

  const [updated] = await readAll(kanjis);
  assert.deepEqual([updated.character, updated.meaning, updated.level], ['学', 'Học tập', 'N5']);
});

test('nội dung của bài: ghi đè cả danh sách, đúng thứ tự, bỏ mã lặp', async () => {
  const lesson = await makeLesson();
  const [a, b, c] = [await makeWord(), await makeWord(), await makeWord()];
  await saveLessonLinks({ kind: 'vocabulary', lessonId: lesson._id, ids: [c._id, a._id, c._id] });
  await saveLessonLinks({ kind: 'vocabulary', lessonId: lesson._id, ids: [b._id, a._id] });
  assert.deepEqual(await db()('lesson_vocabularies').orderBy('position').pluck('vocabulary_id'), [b._id, a._id]);

  const kanji = await makeKanji();
  await saveLessonLinks({ kind: 'kanji', lessonId: lesson._id, ids: [kanji._id] });
  await saveLessonLinks({ kind: 'kanji', lessonId: lesson._id, ids: [] });
  assert.equal((await db()('lesson_kanjis')).length, 0);
});

test('video của bài được thay cả bộ, giữ thứ tự và lời thoại', async () => {
  const lesson = await makeLesson();
  const video = (title) => ({ title, url: `/uploads/${title}.mp4`, kind: 'scene', transcript: [{ start: 1, text_ja: '駅' }], vocabulary: [] });
  await saveLessonVideos({ lessonId: lesson._id, videos: [video('cũ')] });
  await saveLessonVideos({ lessonId: lesson._id, videos: [video('một'), video('hai')] });

  const saved = await readAll(lessonVideos, { where: { lesson: lesson._id } });
  assert.deepEqual(saved.map((row) => [row.position, row.title]), [[0, 'một'], [1, 'hai']]);
  assert.deepEqual(saved[0].transcript, [{ start: 1, text_ja: '駅' }]);
});
