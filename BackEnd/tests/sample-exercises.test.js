import assert from 'node:assert/strict';
import test from 'node:test';

import { loadVideoKeyPhrases } from '../scripts/lesson-video-phrases.js';
import { buildChoices, exercisesForLesson, grammarExerciseForLesson, SAMPLE_EXERCISES } from '../scripts/sample-exercises.js';
import { SITUATIONAL_LESSONS } from '../scripts/situational-lessons.js';
import { exerciseAnswers, exerciseQuestions, exercises } from '../src/shared/db/tables.js';
import { problemsWriting } from './schema-rules.js';

/**
 * Bài tập mẫu được nạp thẳng vào DB demo, nên lỗi dữ liệu chỉ lộ ra khi người
 * học làm bài. Kiểm ở đây cả những gì MySQL không tự bắt được: đúng một đáp án
 * đúng, đáp án không trùng chữ, và đáp án đúng khớp bảng từ của bài.
 */

const ID = 'x'.repeat(24);

/** Những chỗ MySQL sẽ từ chối khi ghi bài tập này cùng câu hỏi và đáp án của nó. */
const problemsOf = ({ questions, ...exercise }) => [
  ...problemsWriting(exercises, { ...exercise, lesson_id: ID }),
  ...questions.flatMap(({ answers, ...question }, position) => [
    ...problemsWriting(exerciseQuestions, { ...question, exercise: ID, position }),
    ...answers.flatMap((answer, order) => problemsWriting(exerciseAnswers, { ...answer, question: ID, position: order })),
  ]),
];

test('every topic lesson gets a meaning, a reading and a dialogue exercise', () => {
  assert.equal(SAMPLE_EXERCISES.length, SITUATIONAL_LESSONS.length * 3);

  const keys = SAMPLE_EXERCISES.map(({ lessonTitle, exercise }) => `${lessonTitle}:${exercise.title}`);
  assert.equal(new Set(keys).size, keys.length, 'tiêu đề bài tập không được trùng trong một bài');
});

test('every exercise fits its tables', () => {
  for (const { exercise } of SAMPLE_EXERCISES) assert.deepEqual(problemsOf(exercise), [], exercise.title);
});

test('every question has four distinct answers and exactly one is correct', () => {
  for (const { exercise } of SAMPLE_EXERCISES) {
    for (const question of exercise.questions) {
      const contents = question.answers.map((answer) => answer.content);
      assert.equal(contents.length, 4, question.content);
      assert.equal(new Set(contents).size, 4, `đáp án trùng: ${question.content}`);
      assert.equal(question.answers.filter((answer) => answer.is_correct).length, 1, question.content);
    }
  }
});

const exercisesOf = (lesson) => SAMPLE_EXERCISES.filter((row) => row.lessonTitle === lesson.title).map((row) => row.exercise);
const correct = (question) => question.answers.find((a) => a.is_correct).content;

test('the correct answer is the one in the lesson word list', () => {
  const lesson = SITUATIONAL_LESSONS[0];
  const [meaning, reading] = exercisesOf(lesson);
  const first = lesson.vocabularies[0];

  assert.equal(correct(meaning.questions[0]), first.meaning);
  assert.equal(correct(reading.questions[0]), first.hiragana);
  assert.equal(meaning.level, lesson.level);
});

// Mọi bài trong bộ hiện đều có video, nên dựng một bài có hội thoại soạn sẵn
// để nhánh này vẫn được kiểm khi sau này thêm bài chưa có video.
test('lessons without video quiz their authored dialogue', () => {
  const lesson = {
    ...SITUATIONAL_LESSONS[0],
    dialogue: ['Xin chào.', 'Cảm ơn.', 'Xin lỗi.', 'Tạm biệt.'].map((textVi, index) => ({
      speaker: 'A',
      text_ja: `文${index}`,
      reading: `ぶん${index}`,
      text_vi: textVi,
    })),
  };
  const dialogue = exercisesForLesson(lesson).find((exercise) => exercise.title.startsWith('Hội thoại'));

  assert.equal(correct(dialogue.questions[0]), lesson.dialogue[0].text_vi);
  assert.equal(dialogue.type, 'Tổng hợp');
});

test('lessons with video quiz the key phrases of their video script, same exercise title as before', () => {
  const phrases = loadVideoKeyPhrases();
  const lesson = SITUATIONAL_LESSONS.find((l) => phrases.has(l.title));
  const dialogue = exercisesOf(lesson).find((exercise) => exercise.title.startsWith('Hội thoại'));
  const lessonPhrases = phrases.get(lesson.title);

  assert.equal(dialogue.title, `Hội thoại — ${lesson.title.replace(/^Tình huống:\s*/, '')}`);
  assert.equal(dialogue.questions.length, lessonPhrases.length);
  assert.equal(correct(dialogue.questions[0]), lessonPhrases[0].text_vi);
  assert.match(dialogue.description, /mẫu câu trong video/);
});

test('every lesson with video has enough distinct key phrases for a four-choice quiz', () => {
  for (const [title, list] of loadVideoKeyPhrases()) {
    assert.ok(new Set(list.map((p) => p.text_vi)).size >= 4, title);
    assert.equal(new Set(list.map((p) => p.text_ja)).size, list.length, `${title}: mẫu câu lặp lại`);
  }
});

test('kana-only words are not asked for their reading', () => {
  for (const { exercise } of SAMPLE_EXERCISES.filter((row) => row.exercise.title.startsWith('Cách đọc'))) {
    for (const question of exercise.questions) {
      const word = /「(.+)」/.exec(question.content)[1];
      const correct = question.answers.find((a) => a.is_correct).content;
      assert.notEqual(word, correct);
    }
  }
});

test('choices are deterministic and rotate the correct position', () => {
  const pool = ['a', 'b', 'c', 'd', 'e'].map((meaning) => ({ meaning }));
  const pick = (word) => word.meaning;

  assert.deepEqual(buildChoices(pool, 1, pick), buildChoices(pool, 1, pick));
  assert.equal(buildChoices(pool, 0, pick).findIndex((a) => a.is_correct), 0);
  assert.equal(buildChoices(pool, 2, pick).findIndex((a) => a.is_correct), 2);
  // Không đủ ba đáp án nhiễu khác chữ thì không dựng câu hỏi.
  assert.equal(buildChoices([{ meaning: 'a' }, { meaning: 'a' }, { meaning: 'b' }], 0, pick), null);
});

test('reading exercises are filed under Kanji so that filter is never empty', () => {
  const types = new Map(SAMPLE_EXERCISES.map(({ exercise }) => [exercise.title.split(' — ')[0], exercise.type]));
  assert.deepEqual(Object.fromEntries(types), {
    'Nghĩa của từ': 'Từ vựng',
    'Cách đọc': 'Kanji',
    'Hội thoại': 'Tổng hợp',
  });
});

const grammarOf = (title, meaning, index) => ({
  title,
  meaning,
  structure: `cấu trúc ${index}`,
  examples: [
    { sentence: `例${index}。`, meaning: `Ví dụ ${index}.` },
    { sentence: `文${index}。`, meaning: `Câu ${index}.` },
  ],
});
const grammarLesson = { title: 'Tình huống: Đi tàu', level: 'N4' };
const grammars = [
  ['〜でしょう', 'Có lẽ, chắc là...'],
  ['〜かもしれません', 'Có lẽ..., không chừng...'],
  ['〜から (lý do)', 'Vì... nên...'],
  ['〜とき', 'Khi...'],
  ['Thể bị động (〜られる)', 'Bị..., được...'],
].map(([title, meaning], index) => grammarOf(title, meaning, index));

test('grammar exercises fit their tables and have one correct answer out of four', () => {
  const exercise = grammarExerciseForLesson(grammarLesson, grammars);

  assert.deepEqual(problemsOf(exercise), []);
  assert.equal(exercise.type, 'Ngữ pháp');
  assert.equal(exercise.title, 'Ngữ pháp — Đi tàu');
  assert.equal(exercise.level, 'N4');
  for (const question of exercise.questions) {
    assert.equal(new Set(question.answers.map((answer) => answer.content)).size, 4, question.content);
    assert.equal(question.answers.filter((answer) => answer.is_correct).length, 1, question.content);
  }
});

test('a pattern with a similar meaning is never offered as a wrong answer', () => {
  const [maybe] = grammarExerciseForLesson(grammarLesson, grammars).questions;

  assert.match(maybe.content, /〜でしょう/);
  assert.equal(correct(maybe), 'Có lẽ, chắc là...');
  assert.ok(!maybe.answers.some((answer) => answer.content === 'Có lẽ..., không chừng...'));
});

test('a pattern name does not give its own meaning away', () => {
  const asked = grammarExerciseForLesson(grammarLesson, grammars).questions.map((question) => question.content);

  assert.ok(asked.includes('Trong câu「例2。」, mẫu「〜から」diễn tả điều gì?'));
  assert.ok(!asked.some((content) => content.includes('lý do') || content.includes('Thể bị động')));
});

test('a lesson with too few patterns gets no grammar exercise', () => {
  assert.equal(grammarExerciseForLesson(grammarLesson, []), null);
  assert.equal(grammarExerciseForLesson(grammarLesson, grammars.slice(0, 2)), null);
});
