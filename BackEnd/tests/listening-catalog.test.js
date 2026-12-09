import assert from 'node:assert/strict';
import test from 'node:test';

import {
  MAX_QUESTIONS,
  PASS_SCORE,
  blankableWords,
  buildSession,
  clipKind,
  keywordsOf,
  numberVariants,
  numbersIn,
  publicQuestion,
  scoreSession,
  speakerLabel,
  summaryOf,
} from '../src/modules/listening/listening-catalog.js';
import {
  UNIT_ID_PATTERN,
  createListeningContent,
  rubyMarkup,
  rubyParts,
  unitIdOf,
  unitsFrom,
} from '../src/modules/listening/listening-content.js';
import { LISTENING_FIXTURE } from './listening.fixture.js';

const content = createListeningContent({ load: () => LISTENING_FIXTURE });
const unitOf = (id) => content.unit(id);
const sessionOf = (id, seed) => {
  const unit = unitOf(id);
  return buildSession({ unit, pool: content.bookOf(unit.book), seed });
};
const lineOf = (unit, ref) => unit.clips[ref.clip].lines[ref.index];

test('mỗi hoạt động thành một bài nghe, mỗi file một đoạn; mã và URL ổn định', () => {
  const units = unitsFrom(LISTENING_FIXTURE);
  assert.deepEqual(units.map((unit) => unit.id), ['x03-1', 'x05-1', 'x05-3', 'x13-1', 'x16-1', 'z16-1']);
  assert.ok(units.every((unit) => UNIT_ID_PATTERN.test(unit.id)));
  assert.equal(unitIdOf('elementary1', 7, 12), 'y07-12');

  const fish = units[1];
  assert.equal(fish.topic, 3);
  assert.equal(fish.topic_vi, 'Món ăn yêu thích');
  assert.equal(fish.clips.length, 2);
  assert.equal(fish.clips[0].url, '/media/listening/X_%5B05-01%5D_kiku.mp3', 'ngoặc vuông trong tên file được mã hoá');
  assert.deepEqual(fish.clips[0].lines[0], {
    index: 0,
    speaker: '佐々木',
    text: 'カムラーさん、魚、好きですか？',
    ruby: 'カムラーさん、{魚|さかな}、{好|す}きですか？',
  });

  const summary = summaryOf(fish);
  assert.equal(summary.clip_count, 2);
  assert.ok(!('clips' in summary), 'danh sách không lộ lời thoại');
  assert.deepEqual(content.bookOf('elementary2').map((unit) => unit.id), ['z16-1']);
  assert.equal(content.unit('x99-1'), null);
});

test('furigana tách thành phần chữ và cách đọc, ghép lại không đổi', () => {
  const markup = '{野菜|やさい}は{好|す}きじゃないです。';
  assert.deepEqual(rubyParts(markup), [['野菜', 'やさい'], ['は', null], ['好', 'す'], ['きじゃないです。', null]]);
  assert.equal(rubyMarkup(rubyParts(markup)), markup);
  assert.deepEqual(rubyParts('はい。'), [['はい。', null]]);
});

test('từ đục lỗ: danh từ chữ Hán và katakana; không tách đuôi động từ, tên người hay đơn vị sau số', () => {
  const words = (ruby) => blankableWords({ text: '', ruby }).map((word) => word.answer);
  assert.deepEqual(words('マリさんは、{魚|さかな}、{好|す}きですか？'), ['さかな']);
  assert.deepEqual(words('じゃあ、コーヒーをください。'), ['コーヒー']);
  assert.deepEqual(words('300{円|えん}です。'), []);
  assert.deepEqual(words('{野菜|やさい}は{好|す}きじゃないです。'), ['やさい']);
});

test('con số trong câu và phương án dễ nghe nhầm', () => {
  assert.deepEqual(
    numbersIn('いいえ、空港は23番のバスです。1,980円。').map(({ raw, value, counter }) => ({ raw, value, counter })),
    [{ raw: '23番', value: 23, counter: '番' }, { raw: '1,980円', value: 1980, counter: '円' }],
  );
  const [price] = numbersIn('1,980円');
  const variants = numberVariants(price);
  assert.ok(variants.length >= 3);
  assert.ok(variants.every((text) => /^\d{1,3}(,\d{3})*円$/.test(text) && text !== '1,980円'), variants.join(' '));
  assert.ok(variants.includes('7,980円'), 'いち ↔ しち là cặp hay nghe nhầm');

  const [hour] = numbersIn('7時');
  assert.ok(numberVariants(hour).every((text) => Number.parseInt(text, 10) <= 24), 'giờ không vượt 24');
});

test('đoạn là hội thoại, lời một người hay thông báo; vai đổi sang tiếng Việt', () => {
  assert.equal(clipKind(unitOf('x05-1').clips[0]), 'dialogue');
  assert.equal(clipKind(unitOf('z16-1').clips[0]), 'announcement');
  assert.equal(clipKind({ lines: [{ speaker: '上司' }, { speaker: '上司' }] }), 'monologue');
  assert.equal(speakerLabel('店員'), 'Nhân viên cửa hàng');
  assert.equal(speakerLabel('佐々木'), '佐々木');
});

test('cùng hạt giống thì cùng bộ câu hỏi; hạt giống khác thì bộ khác', () => {
  assert.deepEqual(sessionOf('x05-1', 42), sessionOf('x05-1', 42));
  const seeds = [1, 2, 3, 4, 5].map((seed) => JSON.stringify(sessionOf('x05-1', seed)));
  assert.ok(new Set(seeds).size > 1);
});

test('đáp án của mọi dạng khớp với lời thoại thật của đoạn', () => {
  for (const unit of content.units()) {
    for (const seed of [1, 7, 99, 12345]) {
      const questions = buildSession({ unit, pool: content.bookOf(unit.book), seed });
      assert.ok(questions.length <= MAX_QUESTIONS);
      for (const question of questions) {
        const answer = question.choices[question.answer];
        const clip = unit.clips[question.clip];
        assert.equal(new Set(question.choices).size, question.choices.length, `${unit.id} ${question.type}: phương án trùng`);
        const line = question.line && lineOf(unit, question.line);
        const heard = new Set(clip.lines.map((other) => other.text));
        switch (question.type) {
          case 'gist':
            assert.equal(answer, unit.title_vi);
            break;
          case 'hear_sentence':
            assert.equal(answer, line.text);
            assert.ok(question.choices.filter((choice) => heard.has(choice)).length === 1, 'chỉ một câu có trong đoạn');
            break;
          case 'fill_blank':
            assert.ok(blankableWords(line).some((word) => word.answer === answer));
            assert.ok(question.text.includes('＿＿＿'));
            break;
          case 'number':
            assert.equal(question.text.replace('＿＿＿', answer), line.text);
            break;
          case 'response':
            assert.equal(answer, clip.lines[line.index + 1].text);
            assert.ok(question.choices.filter((choice) => heard.has(choice)).length === 1);
            break;
          case 'speaker':
            assert.equal(answer, speakerLabel(line.speaker));
            break;
          case 'opening':
            assert.equal(line.index, 0);
            assert.equal(answer, line.text);
            break;
          default:
            assert.fail(`dạng lạ ${question.type}`);
        }
      }
    }
  }
});

test('câu hỏi co giãn theo đoạn: số thì hỏi số, có tên người thì hỏi ai nói, thông báo thì hỏi thông báo', () => {
  const typesOf = (id) => new Set([1, 2, 3, 4, 5, 6].flatMap((seed) => sessionOf(id, seed).map((question) => question.type)));
  assert.ok(typesOf('x16-1').has('number'), 'hỏi giá tiền');
  assert.ok(typesOf('x05-1').has('speaker'), 'hỏi ai nói');
  assert.ok(!typesOf('x05-3').has('speaker'), 'A/B thì không hỏi ai nói');
  assert.ok(typesOf('x05-1').has('opening') || typesOf('x05-1').has('response'));

  const announcement = sessionOf('z16-1', 3);
  assert.ok(announcement.length > 0);
  assert.ok(announcement.every((question) => question.type !== 'speaker' && question.type !== 'response'));
  assert.ok(sessionOf('z16-1', 3).some((question) => question.type === 'number'), 'thông báo có số tầng');
});

test('một lượt có câu ý chính và xoay vòng nhiều dạng, không lặp lại cùng một câu', () => {
  const questions = sessionOf('x05-1', 8);
  assert.equal(questions[0].type, 'gist');
  assert.deepEqual(questions.map((question) => question.id), questions.map((_, index) => `q${index + 1}`));
  assert.ok(new Set(questions.map((question) => question.type)).size >= 4);
  const keys = questions.filter((question) => question.line).map((question) => `${question.type}:${question.line.clip}:${question.line.index}`);
  assert.equal(new Set(keys).size, keys.length);
});

test('câu hỏi gửi cho client không có đáp án', () => {
  const [question] = sessionOf('x05-1', 5);
  const shown = publicQuestion(question);
  assert.ok(!('answer' in shown));
  assert.deepEqual(shown.choices, question.choices);
});

test('từ cần chú ý: chữ Hán có furigana, hay gặp nhất trước', () => {
  assert.deepEqual(keywordsOf(unitOf('x05-1'), 3), [
    { word: '好', reading: 'す' },
    { word: '魚', reading: 'さかな' },
    { word: '肉', reading: 'にく' },
  ]);
});

test('chấm: bỏ trống là sai, id lạ bị bỏ qua, đạt từ 60 điểm', () => {
  const questions = sessionOf('x05-1', 11);
  const right = questions.map((question) => ({ question_id: question.id, choice: question.answer }));
  const all = scoreSession({ questions, answers: [...right, { question_id: 'q99', choice: 1 }] });
  assert.equal(all.score, 100);
  assert.equal(all.passed, true);
  assert.equal(all.review.length, questions.length);
  assert.deepEqual(all.review[0].clip, questions[0].clip);

  const half = Math.ceil(questions.length / 2) - 1;
  const partial = scoreSession({ questions, answers: right.slice(0, half) });
  assert.equal(partial.correctCount, half);
  assert.equal(partial.passed, partial.score >= PASS_SCORE);
  assert.ok(partial.review.slice(half).every((row) => row.choice === null && row.correct === false));
});
