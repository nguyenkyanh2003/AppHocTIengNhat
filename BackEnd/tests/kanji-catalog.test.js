import { test } from 'node:test';
import assert from 'node:assert/strict';

import {
  buildKanjiDocument,
  jlptLevelsOf,
  missingFields,
  parseKanjidic,
  pickExamples,
  planCatalog,
  withStoredLevels,
} from '../scripts/kanji-catalog.js';

// Rút gọn từ mục thật của 学 và 語 trong KANJIDIC2.
const KANJIDIC = `<kanjidic2>
<character>
<literal>学</literal>
<radical><rad_value rad_type="classical">39</rad_value><rad_value rad_type="nelson_c">8</rad_value></radical>
<misc><grade>1</grade><stroke_count>8</stroke_count><freq>63</freq><jlpt>4</jlpt></misc>
<reading_meaning><rmgroup>
<reading r_type="pinyin">xue2</reading>
<reading r_type="vietnam">Học</reading>
<reading r_type="ja_on">ガク</reading>
<reading r_type="ja_kun">まな.ぶ</reading>
<meaning>study</meaning><meaning>learning</meaning>
<meaning m_lang="fr">étudier</meaning>
</rmgroup></reading_meaning>
</character>
<character>
<literal>語</literal>
<radical><rad_value rad_type="classical">149</rad_value></radical>
<misc><stroke_count>14</stroke_count><freq>301</freq></misc>
<reading_meaning><rmgroup>
<reading r_type="vietnam">ngữ</reading><reading r_type="vietnam">Ngứ</reading>
<reading r_type="ja_on">ゴ</reading>
<reading r_type="ja_kun">かた.る</reading><reading r_type="ja_kun">かた.らう</reading>
<meaning>word</meaning><meaning>speech</meaning><meaning>language</meaning>
</rmgroup></reading_meaning>
</character>
<character><literal>龘</literal><misc><stroke_count>48</stroke_count></misc></character>
</kanjidic2>`;

test('đọc KANJIDIC2: bộ thủ Khang Hy, số nét, độ phổ biến, âm, nghĩa tiếng Anh', () => {
  const entries = parseKanjidic(KANJIDIC, new Set(['学', '語']));

  assert.equal(entries.size, 2, 'bỏ chữ ngoài danh sách cần');
  assert.deepEqual(entries.get('学'), {
    character: '学',
    radical: 39,
    strokeCount: 8,
    frequency: 63,
    hanviet: ['Học'],
    onyomi: ['ガク'],
    kunyomi: ['まな.ぶ'],
    meaningsEn: ['study', 'learning'],
  });
});

test('cấp JLPT mới lấy từ jlpt_new, chữ ngoài JLPT bị bỏ', () => {
  const levels = jlptLevelsOf({ 学: { jlpt_new: 5 }, 語: { jlpt_new: 5 }, 龘: { jlpt_new: null }, 会: { jlpt_new: 4 } });
  assert.deepEqual([...levels], [['学', 'N5'], ['語', 'N5'], ['会', 'N4']]);
});

test('từ ví dụ: cùng cấp trước, rồi dễ hơn, từ ngắn trước, từ khó hơn xếp cuối', () => {
  const vocabularies = [
    { word: '言語学', hiragana: 'げんごがく', meaning: 'ngôn ngữ học', level: 'N1' },
    { word: '英語', hiragana: 'えいご', meaning: 'tiếng Anh', level: 'N4' },
    { word: '日本語', hiragana: 'にほんご', meaning: 'tiếng Nhật', level: 'N5' },
    { word: '語', hiragana: 'ご', meaning: '', level: 'N4' },
    { word: '物語', hiragana: 'ものがたり', meaning: 'câu chuyện', level: 'N3' },
  ];
  assert.deepEqual(
    pickExamples('語', 'N4', vocabularies).map((example) => example.word),
    ['英語', '日本語', '物語'],
  );
});

test('chữ mới: âm Hán Việt và nghĩa soạn tay thắng dữ liệu KANJIDIC2', () => {
  const entry = parseKanjidic(KANJIDIC).get('語');
  const handWritten = buildKanjiDocument(entry, { level: 'N5', vietnamese: ['Ngữ', 'ngôn ngữ'] });
  assert.equal(handWritten.hanviet, 'Ngữ');
  assert.equal(handWritten.meaning, 'ngôn ngữ');
  assert.equal(handWritten.meaning_en, 'word; speech; language');
  assert.equal(handWritten.radical, 149);

  const fromKanjidic = buildKanjiDocument(entry, { level: 'N3' });
  assert.equal(fromKanjidic.hanviet, 'Ngữ', 'âm đầu tiên, viết hoa chữ đầu');
  assert.equal(fromKanjidic.meaning, undefined, 'không có nghĩa tiếng Việt thì để trống, không đoán');
});

test('chữ đã có chỉ được điền trường thiếu, không bị ghi đè', () => {
  const existing = { character: '学', hanviet: 'Học', meaning: 'Học, học tập', examples: [{ word: '学生' }], radical: null };
  const fresh = { hanviet: 'Hoc', meaning: 'khác', examples: [{ word: '大学' }], radical: 39, stroke_count: 8, level: 'N5' };
  assert.deepEqual(missingFields(existing, fresh), { radical: 39, stroke_count: 8, level: 'N5' });
});

test('kế hoạch: chữ mới xếp theo cấp rồi độ phổ biến, chữ đã có chỉ điền thiếu', () => {
  const entries = parseKanjidic(KANJIDIC);
  const levels = new Map([['語', 'N5'], ['学', 'N5']]);
  const { inserts, updates } = planCatalog({
    entries,
    levels,
    existing: [{ _id: 'k1', character: '語', hanviet: 'Ngữ', meaning: 'lời nói', examples: [] }],
    strokes: new Map([['学', '<svg/>']]),
  });

  assert.deepEqual(inserts.map((doc) => doc.character), ['学']);
  assert.equal(inserts[0].stroke_order_svg, '<svg/>');
  assert.equal(updates.length, 1);
  assert.equal(updates[0].id, 'k1');
  assert.equal(updates[0].set.radical, 149);
  assert.equal(updates[0].set.hanviet, undefined);
});

test('chữ có trong kho mà danh sách JLPT bỏ sót vẫn được điền, theo cấp đang lưu', () => {
  const levels = withStoredLevels(
    new Map([['日', 'N5']]),
    [
      { character: '日', level: 'N4' },
      { character: '分', level: 'N5' },
      { character: '鬱', level: 'N1' },
    ],
    ['N5', 'N4'],
  );
  assert.deepEqual([...levels], [
    ['日', 'N5'],
    ['分', 'N5'],
  ]);
});
