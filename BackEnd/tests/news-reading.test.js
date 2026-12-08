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
