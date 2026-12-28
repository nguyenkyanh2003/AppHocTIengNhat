import assert from 'node:assert/strict';
import test from 'node:test';

import { grammarRepository as grammar } from '../../src/modules/grammar/grammar.repository.js';
import { hanvietRepository } from '../../src/modules/hanviet/hanviet.repository.js';
import { kanjiRepository as kanji } from '../../src/modules/kanji/kanji.repository.js';
import { lessonContentRepository as lessonContent } from '../../src/modules/lessons/lesson-content.repository.js';
import { lessonRepository } from '../../src/modules/lessons/lesson.repository.js';
import { newsReadingRepository } from '../../src/modules/news/news-reading.repository.js';
import { newsRepository } from '../../src/modules/news/news.repository.js';
import { searchRepository } from '../../src/modules/search/search.repository.js';
import { createSearchService } from '../../src/modules/search/search.service.js';
import { vocabularyRepository as vocabulary } from '../../src/modules/vocabulary/vocabulary.repository.js';
import { isDuplicateKeyError } from '../../src/shared/db/duplicate-key.js';
import * as tables from '../../src/shared/db/tables.js';
import { insert, makeExercise, makeGrammar, makeKanji, makeLesson, makeWord, useDatabase } from './support.js';

const db = useDatabase();
const NONE = 'f'.repeat(24);
const plain = (rows) => rows.map((row) => ({ ...row }));
const linksOf = async (table, column, lesson) =>
  (await db()(table).where({ lesson_id: lesson._id }).orderBy('position').pluck(column));

// ---------------------------------------------------------------- từ vựng

test('từ vựng: ba kiểu sắp xếp ổn định, từ chưa gán cấp xếp cuối, lật trang không lặp không sót', async () => {
  const words = [];
  for (const level of ['N1', 'N5', undefined, 'N5', 'N3']) words.push(await makeWord({ level }));
  const [n1, a, none, b, n3] = words.map((word) => word._id);
  const ids = async (sortBy) => {
    const seen = [];
    for (let skip = 0; skip < 5; skip += 2) seen.push(...(await vocabulary.findPage({ filter: {}, sortBy, skip, limit: 2 })).map((w) => w._id));
    return seen;
  };
  assert.deepEqual(await ids('difficulty'), [a, b, n3, n1, none]);
  assert.deepEqual(await ids('newest'), [n3, b, none, a, n1]);
  assert.deepEqual(await ids('alphabet'), [n1, a, none, b, n3]);
});

test('từ vựng: lọc theo từ khoá, cấp, đã học và chưa học; đếm khớp với danh sách', async () => {
  const [bridge, water, cat] = [
    await makeWord({ word: '橋', hiragana: 'はし', meaning: 'Cây cầu' }),
    await makeWord({ word: '水', hiragana: 'みず', meaning: 'nước', level: 'N4' }),
    await makeWord({ word: '猫', hiragana: 'ねこ', meaning: 'con mèo' }),
  ];
  const find = async (filter) => {
    const rows = await vocabulary.findAll({ filter, sortBy: 'alphabet' });
    assert.equal(await vocabulary.count(filter), rows.length);
    return rows.map((row) => row._id);
  };
  assert.deepEqual(await find({ search: 'CẦU' }), [bridge._id]);
  assert.deepEqual(await find({ search: 'みず', level: 'N4' }), [water._id]);
  assert.deepEqual(await find({ search: 'みず', level: 'N5' }), []);
  assert.deepEqual(await find({ onlyIds: [cat._id], level: undefined }), [cat._id]);
  assert.deepEqual(await find({ onlyIds: [] }), []);
  assert.deepEqual((await find({ excludeIds: [cat._id] })).sort(), [bridge._id, water._id].sort());
  assert.equal((await find({ excludeIds: [] })).length, 3);
});

test('từ vựng: kèm bài học khi có, thiếu bài thì không có trường lesson', async () => {
  const lesson = await makeLesson({ title: 'Chào hỏi' });
  const [inLesson, free] = [await makeWord({ lesson: lesson._id }), await makeWord()];
  assert.deepEqual((await vocabulary.findPopulatedById(inLesson._id)).lesson, { _id: lesson._id, title: 'Chào hỏi', level: 'N5' });
  assert.equal('lesson' in (await vocabulary.findPopulatedById(free._id)), false);
  assert.equal(await vocabulary.findPopulatedById(NONE), null);
  assert.deepEqual((await vocabulary.findByIdsInOrder([free._id, NONE, inLesson._id])).map((word) => word._id), [free._id, inLesson._id]);
});

test('từ liên quan: chung chữ Hán, cùng cấp trước, bỏ tên riêng, giữ từ chưa có chủ đề', async () => {
  const target = await makeWord({ word: '学生', topic: 'school' });
  const far = await makeWord({ word: '学者', level: 'N1' });
  const near = await makeWord({ word: '大学' });
  await makeWord({ word: '桜大学', topic: 'proper' });
  await makeWord({ word: '水', topic: 'school' });
  const related = await vocabulary.findRelated({ vocabulary: target, characters: ['学', '生'], limit: 5 });
  assert.deepEqual(related.map((word) => word._id), [near._id, far._id]);
  const byTopic = await vocabulary.findRelated({ vocabulary: { ...target, word: 'がくせい' }, characters: [], limit: 5 });
  assert.deepEqual(byTopic.map((word) => word.word), ['水']);
});

test('thêm nhiều từ trả đúng thứ tự; tìm từ đã có theo cặp chữ và cách đọc; trùng cặp là lỗi trùng khoá', async () => {
  const doc = (word, hiragana) => ({ word, hiragana, meaning: 'm', level: 'N5' });
  const saved = await vocabulary.insertMany([doc('上手', 'じょうず'), doc('上手', 'うわて')]);
  assert.deepEqual(saved.map((word) => word.hiragana), ['じょうず', 'うわて']);
  assert.deepEqual(plain(await vocabulary.findExistingWords([{ word: '上手', hiragana: 'うわて' }, { word: '上手', hiragana: 'かみて' }])), [
    { word: '上手', hiragana: 'うわて' },
  ]);
  await assert.rejects(vocabulary.create(doc('上手', 'うわて')), (error) => isDuplicateKeyError(error));
  assert.equal((await vocabulary.updateById(saved[0]._id, { meaning: 'giỏi' })).meaning, 'giỏi');
  assert.equal(await vocabulary.deleteById(saved[0]._id), true);
  assert.equal(await vocabulary.deleteById(saved[0]._id), false);
});

// ----------------------------------------------------------------- bài học

test('bài học: danh sách N5 trước rồi theo thứ tự bài, không kèm phần nặng; nội dung là mã theo thứ tự', async () => {
  const n4 = await makeLesson({ level: 'N4', order: 1 });
  const second = await makeLesson({ order: 2, title: 'Bài hai' });
  const first = await makeLesson({ order: 1, content_html: '<p>x</p>', type: 'Hội thoại, Từ vựng', description: 'mua sắm' });
  const [a, b] = [await makeWord(), await makeWord()];
  await db()('lesson_vocabularies').insert([{ lesson_id: first._id, vocabulary_id: b._id, position: 0 }, { lesson_id: first._id, vocabulary_id: a._id, position: 1 }]);
  await insert(tables.lessonVideos, { lesson: first._id, position: 0, title: 'v', url: 'u', description: 'd', source: 's', duration_seconds: 9, transcript: [{ text: 'x' }] });

  const list = await lessonRepository.findMany({ filter: {}, skip: 0, limit: 10 });
  assert.deepEqual(list.map((lesson) => lesson._id), [first._id, second._id, n4._id]);
  assert.deepEqual(list[0].vocabularies, [b._id, a._id]);
  assert.equal('content_html' in list[0] || 'transcript' in list[0].videos[0], false);
  assert.deepEqual([list[1].vocabularies, list[1].videos], [[], []]);
  assert.equal(await lessonRepository.count({ type: 'từ vựng' }), 1);
  assert.equal(await lessonRepository.count({ search: 'MUA SẮM', level: 'N5' }), 1);

  const detail = await lessonRepository.findById(first._id);
  assert.deepEqual(detail.vocabularies.map((word) => word.word), [b.word, a.word]);
  assert.deepEqual(detail.videos[0].transcript, [{ text: 'x' }]);
  assert.equal(await lessonRepository.findById(NONE), null);
});

test('chi tiết bài bỏ ngữ pháp đã ẩn; đọc theo khoá ngoại cũng bỏ; đếm liên quan đủ bốn loại', async () => {
  const lesson = await makeLesson({ situation: 'food' });
  const [shown, hidden] = [await makeGrammar({ lesson_id: lesson._id }), await makeGrammar({ lesson_id: lesson._id, is_active: false })];
  await db()('lesson_grammars').insert([shown, hidden].map((item, position) => ({ lesson_id: lesson._id, grammar_id: item._id, position })));
  await makeWord({ lesson: lesson._id });
  await makeKanji({ lessonId: lesson._id });
  await makeExercise({ lesson });
  assert.deepEqual((await lessonRepository.findById(lesson._id)).grammars.map((item) => item._id), [shown._id]);
  assert.deepEqual((await lessonRepository.findActiveGrammarsByLesson(lesson._id)).map((item) => item._id), [shown._id]);
  assert.equal((await lessonRepository.findVocabulariesByLesson(lesson._id)).length, 1);
  assert.equal((await lessonRepository.findKanjisByLesson(lesson._id)).length, 1);
  assert.deepEqual(await lessonRepository.countRelated([lesson._id]), { vocabulary: 1, kanji: 1, grammar: 1, exercise: 1 });
  await makeLesson({ level: 'N4', situation: 'travel' });
  assert.deepEqual(await lessonRepository.distinctSituations({ level: 'N4' }), ['travel']);
  assert.equal((await lessonRepository.distinctSituations()).length, 2);
});

test('thống kê bài học: cấp N1 → N5, loại nhiều nhất trước, bỏ loại trống', async () => {
  for (const [level, type] of [['N5', 'Hội thoại'], ['N5', 'Ngữ pháp'], ['N4', 'Ngữ pháp'], ['N4', '']]) await makeLesson({ level, type });
  const stats = await lessonRepository.aggregateStats();
  assert.equal(stats.totalLessons, 4);
  assert.deepEqual(plain(stats.byLevel), [{ _id: 'N4', count: 2 }, { _id: 'N5', count: 2 }]);
  assert.deepEqual(plain(stats.byType), [{ _id: 'Ngữ pháp', count: 2 }, { _id: 'Hội thoại', count: 1 }]);
});

test('sửa, xoá bài học không có là null và false; sửa chỉ ghi trường được gửi', async () => {
  const lesson = await makeLesson({ description: 'cũ' });
  assert.deepEqual([(await lessonRepository.updateById(lesson._id, { title: 'Mới' })).title, lesson.description], ['Mới', 'cũ']);
  assert.equal(await lessonRepository.updateById(NONE, { title: 'x' }), null);
  assert.equal(await lessonRepository.deleteById(lesson._id), true);
  assert.equal(await lessonRepository.deleteById(lesson._id), false);
});

test('xoá bài học chỉ còn ngữ pháp đã ẩn: xoá được, ngữ pháp ẩn rời khỏi bài', async () => {
  const lesson = await makeLesson();
  const hidden = await makeGrammar({ lesson_id: lesson._id, is_active: false });
  assert.equal((await lessonRepository.countRelated([lesson._id])).grammar, 0);
  assert.equal(await lessonRepository.deleteById(lesson._id), true);
  assert.equal((await db()('grammars').where({ id: hidden._id }).first()).lesson_id, null);
});

test('bài học còn ngữ pháp đang dùng thì khoá ngoại chặn xoá, không gỡ nhầm mục nào', async () => {
  const lesson = await makeLesson();
  const [shown, hidden] = [await makeGrammar({ lesson_id: lesson._id }), await makeGrammar({ lesson_id: lesson._id, is_active: false })];
  await assert.rejects(lessonRepository.deleteById(lesson._id), { errno: 1451 });
  const kept = await db()('grammars').whereIn('id', [shown._id, hidden._id]).pluck('lesson_id');
  assert.deepEqual(kept, [lesson._id, lesson._id]);
});

test('tạo và sửa bài học trả đủ trường nội dung như danh sách, là mã theo thứ tự', async () => {
  const created = await lessonRepository.create({ title: 'Bài mới', level: 'N5', order: 1 });
  assert.deepEqual([created.videos, created.vocabularies, created.grammars, created.kanjis], [[], [], [], []]);
  const word = await makeWord({ lesson: created._id });
  await db()('lesson_vocabularies').insert({ lesson_id: created._id, vocabulary_id: word._id, position: 0 });
  assert.deepEqual((await lessonRepository.updateById(created._id, { title: 'Đổi tên' })).vocabularies, [word._id]);
});

test('gắn nội dung vào bài: nối vào cuối, không lặp; bài chưa có dòng nối thì bỏ qua để không che khoá ngoại', async () => {
  const [from, to, plainLesson] = [await makeLesson(), await makeLesson(), await makeLesson()];
  const [a, b] = [await makeWord(), await makeWord()];
  await db()('lesson_vocabularies').insert([{ lesson_id: from._id, vocabulary_id: a._id, position: 0 }, { lesson_id: to._id, vocabulary_id: b._id, position: 4 }]);
  await db().transaction((session) => lessonContent.move({ kind: 'vocabulary', id: a._id, from: from._id, to: to._id, session }));
  await db().transaction((session) => lessonContent.attach({ kind: 'vocabulary', ids: [a._id, a._id, b._id], lessonId: to._id, session }));
  await db().transaction((session) => lessonContent.attach({ kind: 'vocabulary', ids: [a._id], lessonId: plainLesson._id, session }));
  assert.deepEqual(await linksOf('lesson_vocabularies', 'vocabulary_id', from), []);
  assert.deepEqual(await linksOf('lesson_vocabularies', 'vocabulary_id', to), [b._id, a._id]);
  assert.deepEqual(await linksOf('lesson_vocabularies', 'vocabulary_id', plainLesson), []);
  await lessonContent.detach({ kind: 'vocabulary', id: a._id });
  assert.deepEqual(await linksOf('lesson_vocabularies', 'vocabulary_id', to), [b._id]);
});

test('hai quản trị viên cùng thêm từ vào một bài: đủ cả hai, vị trí không trùng', async () => {
  const lesson = await makeLesson();
  const words = [await makeWord(), await makeWord(), await makeWord()];
  await db()('lesson_vocabularies').insert({ lesson_id: lesson._id, vocabulary_id: words[0]._id, position: 0 });
  await Promise.all(words.slice(1).map((word) =>
    db().transaction((session) => lessonContent.attach({ kind: 'vocabulary', ids: [word._id], lessonId: lesson._id, session }))));
  const positions = await db()('lesson_vocabularies').where({ lesson_id: lesson._id }).orderBy('position').pluck('position');
  assert.deepEqual(positions, [0, 1, 2]);
});

// ------------------------------------------------------- Kanji và ngữ pháp

test('Kanji: tìm cả âm On/Kun trong cột JSON, đếm theo bộ thủ, bài đang dùng chữ', async () => {
  const sun = await makeKanji({ character: '日', hanviet: 'NHẬT', onyomi: ['ニチ'], kunyomi: ['ひ'], radical: 72 });
  await makeKanji({ character: '明', hanviet: 'MINH', radical: 72 });
  await makeKanji({ character: '〇' });
  const lesson = await makeLesson({ title: 'Ngày' });
  await db()('lesson_kanjis').insert({ lesson_id: lesson._id, kanji_id: sun._id, position: 0 });

  for (const search of ['ニチ', 'nhật', '日']) {
    assert.equal((await kanji.search({ filter: { search }, limit: 5 }))[0]._id, sun._id, search);
  }
  assert.deepEqual(plain(await kanji.countByRadical({ level: 'N5' })), [{ radical: 72, count: 2 }]);
  assert.equal(await kanji.count({ radical: 72 }), 2);
  assert.deepEqual(await kanji.findLessonsUsing(sun._id), [{ _id: lesson._id, title: 'Ngày' }]);
  assert.deepEqual(await kanji.findCharacters(['日', '月']), ['日']);
  assert.deepEqual(await kanji.existingLessonIds([lesson._id, NONE]), [lesson._id]);
  assert.equal(await kanji.updateById({ id: NONE, set: { meaning: 'x' } }), null);
});

test('ngữ pháp: thứ tự giáo trình theo cấp rồi theo bài, mẫu chưa gắn bài xếp cuối cấp', async () => {
  const [late, early] = [await makeLesson({ order: 9 }), await makeLesson({ order: 2 })];
  const loose = await makeGrammar({ title: 'c' });
  const second = await makeGrammar({ title: 'b', lesson_id: late._id });
  const first = await makeGrammar({ title: 'a', lesson_id: early._id });
  const n4 = await makeGrammar({ title: '0', level: 'N4' });
  await makeGrammar({ is_active: false });
  const page = await grammar.findPage({ filter: { is_active: true }, sortBy: 'course', skip: 0, limit: 10 });
  assert.deepEqual(page.map((item) => item._id), [first._id, second._id, loose._id, n4._id]);
  assert.deepEqual([page[0].lesson_id._id, page[2].lesson_id], [early._id, null]);
  assert.equal(await grammar.count({ is_active: true, level: 'N5', search: 'A' }), 1);
});

test('ngữ pháp liên quan: ghi, đọc, bỏ mã không có thật; ẩn rồi thêm lại thì bật bản cũ', async () => {
  const other = await makeGrammar();
  const saved = await grammar.create({
    title: '〜ば', structure: 'V', meaning: 'nếu', level: 'N4', difficulty: 2, is_active: true, related_grammar: [other._id, NONE],
  });
  assert.deepEqual(saved.related_grammar, [other._id]);
  assert.deepEqual((await grammar.findActive(saved._id)).related_grammar, [{ _id: other._id, title: other.title, structure: 'V', level: 'N5' }]);
  assert.deepEqual((await grammar.updateById({ id: saved._id, set: { meaning: 'nếu như' } })).related_grammar, [other._id]);

  await grammar.deactivate(saved._id);
  assert.equal(await grammar.findActive(saved._id), null);
  const revived = await grammar.reviveInactive({ level: 'N4', title: '〜ば', set: { meaning: 'mới', related_grammar: [] } });
  assert.deepEqual([revived._id, revived.is_active, revived.meaning, revived.related_grammar], [saved._id, true, 'mới', []]);
  assert.equal(await grammar.reviveInactive({ level: 'N4', title: '〜ば', set: {} }), null);
  assert.equal(await grammar.findLessonId(NONE), undefined);
});

// --------------------------------------------- tin tức, Hán Việt, tìm kiếm

test('tin tức: mới nhất trước, không trả nguồn và lượt xem; bài liên quan cùng cấp', async () => {
  const add = (title, level, day) => insert(tables.news, { title, content_html: '<p>雨</p>', source: 'NHK', views: 9, level, createdAt: new Date(day) });
  const [old, recent, other] = [await add('A', 'N4', '2026-01-01'), await add('B', 'N4', '2026-02-01'), await add('C', undefined, '2026-03-01')];
  const page = await newsRepository.findPage({ filter: { level: 'N4' }, skip: 0, limit: 5 });
  assert.deepEqual(page.map((item) => item._id), [recent._id, old._id]);
  assert.equal('source' in page[0] || 'views' in page[0], false);
  assert.deepEqual((await newsRepository.findRelated({ excludeId: old._id, level: 'N4', limit: 3 })).map((item) => item._id), [recent._id]);
  assert.deepEqual(await newsRepository.findRelated({ excludeId: other._id, level: null, limit: 3 }), []);
  assert.equal(await newsRepository.count({ search: '雨' }), 3);
  assert.deepEqual(await newsReadingRepository.findContent(old._id), { _id: old._id, title: 'A', content_html: '<p>雨</p>' });
});

test('từ điển của chế độ đọc: từ cấp dễ trước, từ chưa gán cấp cuối', async () => {
  for (const [word, level] of [['c', undefined], ['b', 'N1'], ['a', 'N5']]) await makeWord({ word, hiragana: word, level });
  assert.deepEqual((await newsReadingRepository.findWords()).map((word) => word.word), ['a', 'b', 'c']);
});

test('Hán Việt: chỉ lấy từ có âm Hán Việt; câu đố chỉ gồm từ ghép chữ Hán', async () => {
  const word = (text, over) => makeWord({ word: text, hiragana: text, hanviet: 'HỌC', ...over });
  await word('大学', { level: 'N4' });
  await word('学生');
  await word('学ぶ', { hanviet: undefined });
  await word('学');
  const { _id } = await makeKanji({ character: '学' });
  assert.equal((await hanvietRepository.findKanji(_id)).character, '学');
  assert.deepEqual((await hanvietRepository.wordsContaining({ character: '学', limit: 9 })).map((item) => item.word), ['学生', '学', '大学']);
  assert.deepEqual((await hanvietRepository.sampleWords({ level: 'N5', size: 9 })).map((item) => item.word), ['学生']);
});

test('tìm kiếm chung: gõ hiragana ra âm On, okurigana trong âm Kun, ký tự đặc biệt là chữ thường, bỏ ngữ pháp ẩn', async () => {
  const service = createSearchService({ searchRepository });
  await makeKanji({ character: '食', onyomi: ['ショク'], kunyomi: ['た(べる)'], hanviet: 'THỰC' });
  await makeGrammar({ title: '〜べき', is_active: false });
  await makeWord({ word: 'C++', hiragana: 'シープラ', meaning: 'ngôn ngữ (lập trình)' });
  const find = async (q) => (await service.search({ q, limitPerType: 5 })).map((item) => `${item.type}:${item.title}`);
  assert.deepEqual(await find('しょく'), await find('食'));
  assert.equal((await find('たべる')).length, 1);
  assert.equal((await find('c++')).length, 1);
  assert.equal((await find('(lập')).length, 1);
  assert.deepEqual(await find('〜べき'), []);
  assert.deepEqual(await find('"'), []);
});
