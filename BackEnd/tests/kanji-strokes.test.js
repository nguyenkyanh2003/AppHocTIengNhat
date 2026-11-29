import { test } from 'node:test';
import assert from 'node:assert/strict';

import {
  KANJIVG_RELEASE,
  compactKanjiVg,
  kanjiVgFileName,
  kanjiVgUrl,
  radicalOf,
  strokePathsOf,
} from '../scripts/kanji-strokes.js';

// Rút từ file KanjiVG thật của 休 (人 + 木): bộ thủ nằm ở nhóm con thứ nhất,
// nhóm số thứ tự nét ở cuối file.
const KYUU = `<?xml version="1.0" encoding="UTF-8"?>
<!-- Copyright (C) 2009/2010/2011 Ulrich Apel. -->
<svg xmlns="http://www.w3.org/2000/svg" width="109" height="109" viewBox="0 0 109 109">
<g id="kvg:StrokePaths_04f11" style="fill:none;stroke:#000000;">
<g id="kvg:04f11" kvg:element="休">
	<g id="kvg:04f11-g1" kvg:element="亻" kvg:variant="true" kvg:original="人" kvg:position="left" kvg:radical="general">
		<path id="kvg:04f11-s1" kvg:type="㇒" d="M35.75,15c0.13,1.6-0.04,3.69-0.45,5.37"/>
		<path id="kvg:04f11-s2" kvg:type="㇑" d="M29.53,47.75c0.65,0.62,1.15,1.98,1.19,2.94"/>
	</g>
	<g id="kvg:04f11-g2" kvg:element="木" kvg:position="right">
		<path id="kvg:04f11-s3" kvg:type="㇐" d="M47.88,38.39c1.24,0.36,2.63,0.4,3.87,0.28"/>
	</g>
</g>
</g>
<g id="kvg:StrokeNumbers_04f11" style="font-size:8;fill:#808080">
	<text transform="matrix(1 0 0 1 29.50 15.50)">1</text>
	<path d="M0,0L9,9"/>
</g>
</svg>`;

test('tên file KanjiVG là mã Unicode 5 chữ số hex', () => {
  assert.equal(kanjiVgFileName('食'), '098df.svg');
  assert.equal(kanjiVgFileName('人'), '04eba.svg');
  assert.equal(kanjiVgUrl('食'), `https://cdn.jsdelivr.net/gh/KanjiVG/kanjivg@${KANJIVG_RELEASE}/kanji/098df.svg`);
});

test('lấy nét theo đúng thứ tự viết, bỏ nhóm số thứ tự nét', () => {
  assert.deepEqual(strokePathsOf(KYUU), [
    'M35.75,15c0.13,1.6-0.04,3.69-0.45,5.37',
    'M29.53,47.75c0.65,0.62,1.15,1.98,1.19,2.94',
    'M47.88,38.39c1.24,0.36,2.63,0.4,3.87,0.28',
  ]);
});

test('bộ thủ là phần tử của nhóm kvg:radical="general"', () => {
  assert.equal(radicalOf(KYUU), '亻');
  assert.equal(radicalOf('<g kvg:element="水" kvg:radical="tradit">'), '水');
  assert.equal(radicalOf('<g kvg:element="一">'), null);
});

test('SVG rút gọn: mỗi nét một path, kèm bộ thủ và nguồn', () => {
  const { svg, strokeCount, radical } = compactKanjiVg(KYUU);

  assert.equal(strokeCount, 3);
  assert.equal(radical, '亻');
  assert.match(svg, /^<svg [^>]*viewBox="0 0 109 109"/);
  assert.match(svg, /data-radical="亻"/);
  assert.match(svg, /data-source="KanjiVG r\d+ \(CC BY-SA 3\.0\)"/);
  assert.equal(svg.match(/<path d="/g).length, 3);
  assert.ok(!svg.includes('<text'), 'không mang theo số thứ tự nét');
  assert.ok(svg.length < KYUU.length);
});

test('file không có nét nào thì báo lỗi thay vì lưu chữ trống', () => {
  assert.throws(() => compactKanjiVg('<svg></svg>'), /không có nét/);
});
