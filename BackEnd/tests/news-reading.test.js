import assert from 'node:assert/strict';
import test from 'node:test';

import { buildDictionary, buildReading, htmlToBlocks, rubyParts, segmentText } from '../src/modules/news/news-reading.js';
import { createNewsReadingService } from '../src/modules/news/news-reading.service.js';

const WORDS = [
  { _id: 'w1', word: '日本語', hiragana: 'にほんご', meaning: 'tiếng Nhật', hanviet: 'NHẬT BẢN NGỮ', level: 'N5' },
  { _id: 'w2', word: '日本', hiragana: 'にほん', meaning: 'Nhật Bản', level: 'N5' },
  { _id: 'w3', word: '勉強', hiragana: 'べんきょう', meaning: 'học', level: 'N5' },
  { _id: 'w4', word: '始める', hiragana: 'はじめる', meaning: 'bắt đầu', level: 'N4' },
  { _id: 'w5', word: 'カタカナ', hiragana: 'かたかな', meaning: 'chữ katakana', level: 'N5' },
  { _id: 'w6', word: 'から', hiragana: 'から', meaning: 'từ (trợ từ)', level: 'N5' },
  { _id: 'w7', word: '方', hiragana: 'かた', meaning: 'cách', level: 'N5' },
  { _id: 'w8', word: '方', hiragana: 'ほう', meaning: 'phía', level: 'N4' },
];
const KANJI = [
  { character: '毎', hanviet: 'MỖI', meaning: 'mỗi' },
  { character: '日', hanviet: 'NHẬT', meaning: 'ngày, mặt trời' },
  { character: '方', hanviet: 'PHƯƠNG', meaning: 'phương, hướng' },
];

const dictionary = buildDictionary({ words: WORDS, kanji: KANJI });

test('HTML thành khối theo đúng thứ tự: tiêu đề, đoạn, ảnh; bỏ thẻ con và giải mã ký tự', () => {
  assert.deepEqual(
    htmlToBlocks('<h2>見出し</h2>\n<p>一つ<b>目</b>&amp;二つ</p><img src="/a.png" alt=""><li> 項目 </li><p>  </p>'),
    [
      { type: 'heading', level: 2, text: '見出し' },
      { type: 'paragraph', text: '一つ目&二つ' },
      { type: 'image', src: '/a.png' },
      { type: 'paragraph', text: '項目' },
    ],
  );
  assert.deepEqual(htmlToBlocks('一行目<br>二行目'), [
    { type: 'paragraph', text: '一行目' },
    { type: 'paragraph', text: '二行目' },
  ]);
});

test('cắt theo từ dài nhất; từ toàn hiragana không được khớp; chữ Hán lẻ vẫn tra được', () => {
  assert.deepEqual(segmentText('毎日日本語を勉強から始める', dictionary), [
    { text: '毎', kanji: '毎' },
    { text: '日', kanji: '日' },
    { text: '日本語', word: '日本語' },
    { text: 'を' },
    { text: '勉強', word: '勉強' },
    { text: 'から' },
    { text: '始める', word: '始める' },
  ]);
  assert.deepEqual(segmentText('カタカナです。', dictionary), [{ text: 'カタカナ', word: 'カタカナ' }, { text: 'です。' }]);
  // Từ katakana nằm giữa một cụm katakana dài hơn thì không phải từ đó.
  assert.deepEqual(segmentText('カタカナー', dictionary), [{ text: 'カタカナー' }]);
});

test('từ một chữ Hán nằm trong từ ghép chưa có trong từ điển thành chữ Hán lẻ, không mang cách đọc sai', () => {
  assert.deepEqual(segmentText('この方は', dictionary), [{ text: 'この' }, { text: '方', word: '方' }, { text: 'は' }]);
  assert.deepEqual(segmentText('方法', dictionary), [{ text: '方', kanji: '方' }, { text: '法' }]);
  assert.deepEqual(segmentText('日本方', dictionary), [{ text: '日本', word: '日本' }, { text: '方', kanji: '方' }]);
});

test('furigana không lặp phần kana đã có trên mặt chữ', () => {
  assert.deepEqual(rubyParts('始める', 'はじめる'), [{ base: '始', ruby: 'はじ' }, { base: 'める' }]);
  assert.deepEqual(rubyParts('お茶', 'おちゃ'), [{ base: 'お' }, { base: '茶', ruby: 'ちゃ' }]);
  assert.deepEqual(rubyParts('日本語', 'にほんご'), [{ base: '日本語', ruby: 'にほんご' }]);
  assert.deepEqual(rubyParts('カタカナ', 'かたかな'), [{ base: 'カタカナ' }]);
});

/**
 * Kho giữ chú thích của giáo trình (trợ từ đi kèm, đuôi な, お lịch sự) vì thẻ ôn
 * cần chúng; trong bài đọc chúng che mất từ hoặc bị in lên chữ Hán.
 */
test('chú thích của giáo trình không cản khớp từ và không lọt vào furigana', () => {
  const noted = buildDictionary({
    words: [
      { _id: 'n1', word: '簡単「な」', hiragana: 'かんたん「な」', meaning: 'Đơn giản' },
      { _id: 'n2', word: '開きます', hiragana: '[きょうしつを~]ひらきます', meaning: 'Mở [lớp học]' },
      { _id: 'n3', word: '必要', hiragana: 'ひつよう[な]', meaning: 'Cần thiết' },
      { _id: 'n4', word: '後', hiragana: 'のち(に)', meaning: 'Sau' },
      { _id: 'n5', word: '番線', hiragana: 'ばんせん~', meaning: 'Sân ga số -' },
      { _id: 'n6', word: '~円', hiragana: '~えん', meaning: '- Yên' },
      { _id: 'n7', word: '「友達に~」', hiragana: '「ともだちに~」', meaning: 'Gặp [bạn]' },
      { _id: 'n8', word: 'お疲れ様でした。', hiragana: '「どうも」おつかれさまでした。', meaning: 'Cám ơn anh/chị.' },
    ],
  });

  // Phụ tố viết với ~ không thành từ đứng riêng, nên 円 ở cuối không khớp.
  const { title, words } = buildReading({ title: '簡単に開きます。必要な後、番線でお疲れ様でした。円' }, noted);
  assert.deepEqual(title.at(-1), { text: '。円' });
  assert.deepEqual(
    Object.values(words).map(({ word, reading, ruby }) => [word, reading, ruby[0].ruby]),
    [
      ['簡単', 'かんたん', 'かんたん'],
      ['開きます', 'ひらきます', 'ひら'],
      ['必要', 'ひつよう', 'ひつよう'],
      ['後', 'のち', 'のち'],
      ['番線', 'ばんせん', 'ばんせん'],
      ['お疲れ様でした', 'おつかれさまでした', undefined],
    ],
  );
  assert.equal(words['開きます'].meanings[0].meaning, 'Mở [lớp học]');
});

test('từ có お lịch sự: một chữ Hán thì giữ お để không in sai cách đọc trong động từ', () => {
  const polite = buildDictionary({
    words: [
      { _id: 'p1', word: '「お」話', hiragana: '「お」はなし', meaning: 'Câu chuyện' },
      { _id: 'p2', word: '「お」正月', hiragana: '「お」しょうがつ', meaning: 'Tết' },
      { _id: 'p3', word: '城', hiragana: '「お」しろ', meaning: 'Lâu đài' },
    ],
    kanji: [{ character: '話', hanviet: 'THOẠI' }],
  });
  assert.deepEqual(segmentText('話して', polite), [{ text: '話', kanji: '話' }, { text: 'して' }]);

  const { words } = buildReading({ title: 'お話、正月、城' }, polite);
  assert.deepEqual(Object.values(words).map(({ word, reading }) => [word, reading]), [
    ['お話', 'おはなし'],
    ['正月', 'しょうがつ'],
    ['城', 'しろ'],
  ]);
});

test('bảng tra chỉ gồm mục bài dùng; một mặt chữ nhiều nghĩa giữ thứ tự từ điển', () => {
  const reading = buildReading({ title: '方', html: '<p>日本語の勉強</p><img src="/x.png">' }, dictionary);

  assert.deepEqual(reading.title, [{ text: '方', word: '方' }]);
  assert.deepEqual(reading.blocks[1], { type: 'image', src: '/x.png' });
  assert.deepEqual(Object.keys(reading.words).sort(), ['勉強', '方', '日本語']);
  assert.deepEqual(reading.words['方'].meanings, [
    { id: 'w7', meaning: 'cách' },
    { id: 'w8', meaning: 'phía' },
  ]);
  assert.deepEqual(reading.words['日本語'], {
    id: 'w1',
    word: '日本語',
    reading: 'にほんご',
    hanviet: 'NHẬT BẢN NGỮ',
    level: 'N5',
    meanings: [{ id: 'w1', meaning: 'tiếng Nhật' }],
    ruby: [{ base: '日本語', ruby: 'にほんご' }],
  });
  assert.deepEqual(reading.kanji, {});
});

test('service: bài không có là 404; từ điển nạp một lần rồi dùng lại tới khi hết hạn', async () => {
  let clock = 0;
  const loads = [];
  const service = createNewsReadingService({
    repository: {
      async findContent(id) {
        return id === 'n1' ? { title: '日本', content_html: '<p>毎日</p>' } : null;
      },
      async findWords() {
        loads.push('words');
        return WORDS;
      },
      async findKanji() {
        return KANJI;
      },
    },
    now: () => clock,
    ttlMs: 1000,
  });

  const reading = await service.reading('n1');
  assert.deepEqual(reading.title, [{ text: '日本', word: '日本' }]);
  await service.reading('n1');
  assert.equal(loads.length, 1);
  clock = 2000;
  await service.reading('n1');
  assert.equal(loads.length, 2);

  await assert.rejects(service.reading('missing'), (error) => error.status === 404);
});
