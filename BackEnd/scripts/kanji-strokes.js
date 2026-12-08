/**
 * Nét chữ Kanji từ KanjiVG (https://kanjivg.tagaini.net, © Ulrich Apel,
 * CC BY-SA 3.0) — phần thuần của `import-kanji-strokes.js`, không đụng mạng
 * hay DB để test được.
 *
 * KanjiVG có một file SVG 109 × 109 cho mỗi chữ; các `<path>` nằm đúng thứ tự
 * viết và chạy đúng hướng viết, nhóm `<g kvg:radical="general">` đánh dấu bộ
 * thủ. App chỉ cần hai thứ đó, nên file được rút gọn còn khoảng một nửa.
 */

/** Bản phát hành KanjiVG được ghim, để chạy lại script ra đúng dữ liệu cũ. */
export const KANJIVG_RELEASE = 'r20260714';

/** `食` (U+98DF) → `098df.svg`: tên file KanjiVG là mã Unicode 5 chữ số hex. */
export const kanjiVgFileName = (character) => {
  const code = character.codePointAt(0);
  if (code === undefined) throw new Error('Chữ rỗng.');
  return `${code.toString(16).padStart(5, '0')}.svg`;
};

export const kanjiVgUrl = (character, release = KANJIVG_RELEASE) =>
  `https://cdn.jsdelivr.net/gh/KanjiVG/kanjivg@${release}/kanji/${kanjiVgFileName(character)}`;

/**
 * Hai nơi tải cùng một file: jsDelivr trước, GitHub raw dự phòng — jsDelivr đôi
 * khi trả 403 cho vài file dù file có trong bản phát hành.
 */
export const kanjiVgUrls = (character, release = KANJIVG_RELEASE) => [
  kanjiVgUrl(character, release),
  `https://raw.githubusercontent.com/KanjiVG/kanjivg/${release}/kanji/${kanjiVgFileName(character)}`,
];

const escapeAttribute = (value) =>
  value.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');

/**
 * Bộ thủ của chữ: phần tử của nhóm đầu tiên mang `kvg:radical="general"`
 * (bộ theo cách tra thông dụng), không có thì lấy `tradit` / `nelson`.
 */
export const radicalOf = (svg) => {
  for (const kind of ['general', 'tradit', 'nelson']) {
    for (const match of svg.matchAll(/<g\b[^>]*>/g)) {
      const tag = match[0];
      if (!tag.includes(`kvg:radical="${kind}"`)) continue;
      const element = /kvg:element="([^"]+)"/.exec(tag);
      if (element) return element[1];
    }
  }
  return null;
};

const attributeOf = (tag, name) => new RegExp(`${name}="([^"]+)"`).exec(tag)?.[1] ?? null;

/** Cây các nhóm `<g>` của phần nét (bỏ nhóm số thứ tự nét). */
const groupTree = (svg) => {
  const root = { tag: '', children: [] };
  const stack = [root];
  for (const match of strokePart(svg).matchAll(/<g\b[^>]*>|<\/g>/g)) {
    if (match[0] === '</g>') {
      if (stack.length > 1) stack.pop();
      continue;
    }
    const node = { tag: match[0], children: [] };
    stack[stack.length - 1].children.push(node);
    stack.push(node);
  }
  return root;
};

const findCharacterGroup = (node) => {
  for (const child of node.children) {
    if (attributeOf(child.tag, 'kvg:element')) return child;
    const found = findCharacterGroup(child);
    if (found) return found;
  }
  return null;
};

/**
 * Các thành phần cấp một của chữ theo đúng thứ tự KanjiVG chia: 家 → 宀 豕,
 * 休 → 亻 木. Nhóm không mang tên phần tử thì lấy các thành phần bên trong
 * nó; thành phần bị tách đôi (`kvg:part="2"`, như 行 bao quanh 韋 trong 衛)
 * chỉ tính một lần. Dưới hai thành phần thì không có phép cộng nào để chỉ.
 */
export const componentsOf = (svg) => {
  const character = findCharacterGroup(groupTree(svg));
  if (!character) return [];
  const self = attributeOf(character.tag, 'kvg:element');
  const collect = (node) =>
    node.children.flatMap((child) => {
      const part = attributeOf(child.tag, 'kvg:part');
      if (part && part !== '1') return [];
      const element = attributeOf(child.tag, 'kvg:element');
      return element ? [element] : collect(child);
    });
  const parts = collect(character).filter((part) => part !== self);
  return parts.length >= 2 ? parts : [];
};

/** Phần nét của file, cắt trước nhóm số thứ tự nét. */
const strokePart = (svg) => svg.split(/<g\b[^>]*id="kvg:StrokeNumbers/)[0];

/** Dữ liệu `d` của các nét, theo thứ tự viết. Bỏ nhóm số thứ tự nét. */
export const strokePathsOf = (svg) => {
  const paths = svg.split(/<g\b[^>]*id="kvg:StrokeNumbers/)[0];
  return [...paths.matchAll(/<path\b[^>]*\sd="([^"]+)"/g)].map((match) => match[1].trim());
};

/**
 * SVG rút gọn lưu vào `Kanji.stroke_order_svg`: vẫn là SVG hợp lệ (mở bằng
 * trình duyệt là thấy chữ), mỗi nét một `<path>` theo thứ tự viết, bộ thủ ở
 * `data-radical`, các thành phần cấp một ở `data-parts` (cách nhau một dấu
 * cách), nguồn và giấy phép ở `data-source`.
 *
 * @throws khi file không có nét nào — thà báo lỗi còn hơn lưu một chữ trống.
 */
export const compactKanjiVg = (svg, { release = KANJIVG_RELEASE } = {}) => {
  const strokes = strokePathsOf(svg);
  if (strokes.length === 0) throw new Error('File KanjiVG không có nét nào.');
  const radical = radicalOf(svg);
  const parts = componentsOf(svg);

  const attributes = [
    'xmlns="http://www.w3.org/2000/svg"',
    'viewBox="0 0 109 109"',
    radical ? `data-radical="${escapeAttribute(radical)}"` : null,
    parts.length > 0 ? `data-parts="${escapeAttribute(parts.join(' '))}"` : null,
    `data-source="KanjiVG ${release} (CC BY-SA 3.0)"`,
    'fill="none" stroke="#000" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"',
  ].filter(Boolean);

  return {
    svg: `<svg ${attributes.join(' ')}>${strokes.map((d) => `<path d="${escapeAttribute(d)}"/>`).join('')}</svg>`,
    strokeCount: strokes.length,
    radical,
    parts,
  };
};
