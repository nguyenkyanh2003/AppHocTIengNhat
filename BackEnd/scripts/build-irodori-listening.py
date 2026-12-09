"""Dựng kho luyện nghe từ giáo trình 『いろどり 生活の日本語』 (国際交流基金).

Đọc phần 聴解スクリプト ở cuối mỗi bài trong PDF giáo trình, ghép với file
âm thanh cùng số hiệu (05-01 → X_[05-01]_kiku1.mp3) và tên tiếng Việt trong
irodori-vi.json, rồi ghi data/listening/irodori.json cho backend đọc.

Cách chạy (từ thư mục BackEnd, cần `pip install pypdf`):

    python scripts/build-irodori-listening.py <thư mục PDF> data/audio \
        data/listening/irodori-vi.json data/listening/irodori.json

Thư mục PDF chứa X_L01.pdf…Z_L18.pdf và X/Y/Z_contents_jp.pdf, tải ở
https://www.irodori.jpf.go.jp/ (trang PDF của từng quyển). Script chỉ đọc
PDF và thư mục âm thanh, không đụng DB.

PDF đặt furigana thành dòng riêng ngay sau chữ Hán; script ghép lại thành
dạng {魚|さかな} để app hiện furigana, và bỏ furigana của chữ số (7月 → しちがつ).
"""
import json, os, re, sys

sys.stdout.reconfigure(encoding='utf-8')
PDF_DIR, AUDIO, VI, OUT = sys.argv[1:5]

KANJI = r'㐀-鿿々ヶ豈-﫿'
KANA = r'ぁ-ゟ゠-ヿ'
RE_KANJI_END = re.compile(f'[{KANJI}]+$')
RE_KANJI_START = re.compile(f'^[{KANJI}]+')
RE_RUBY = re.compile(f'^[{KANA}]{{1,16}}$')
RE_HEADER = re.compile(r'(入門|初級1|初級2)\s*L\s*\d+\s*-\s*\d+')
RE_ITEM = re.compile(r'^(?:[①-⑳]\s*|会話\s*\d+\s*)?(\d{2}-\d{2})(?:\s*[～~]\s*(\d{2}-\d{2}))?\s*(.*)$')
RE_HEADING = re.compile(r'^(\d{1,2})\.\s*(\S.*)$')
RE_SPEAKER = re.compile(r'^([^：:。、？！]{1,14}?)\s*[：:]\s*(.*)$')


def squash(s):
    """Bỏ khoảng trắng ASCII do PDF chèn vào giữa chữ Nhật, giữ khoảng trắng giữa chữ Latin."""
    s = s.replace('　', '\u0000')
    s = re.sub(r'(?<=[^\x00-\x7f])[ \t]+|[ \t]+(?=[^\x00-\x7f])', '', s)
    s = re.sub(r'[ \t]+', ' ', s)
    return s.replace('\u0000', '　').strip(' 　')


def is_romaji(s):
    return bool(s) and all(ord(c) < 0x250 for c in s) and re.search(r'[A-Za-z]', s)


def clean_title(s):
    return re.sub(r'\s+', '', s)


def lesson_meta(text):
    m = re.search(r'課\s*\n?\s*(\d+)\s+(\S[^\n]*)\n([^\n]*?)▶トピック', text)
    if m:
        return clean_title(m.group(2)), clean_title(m.group(3))
    m = re.search(r'\n(\d+)\s*\n第[\s　]*課\s*([^\n]+)\n([^\n]*?)▶トピック', text)
    if m:
        return clean_title(m.group(2)), clean_title(m.group(3))
    return None, None


RE_ID = re.compile(r'\d{2}-\d{2}')
RE_STOP = re.compile(r'ひらがなのことば|カタカナのことば|意\s*\nいみ\n味を確|漢\s*\nかんじ\n字のことば|文\s*\nぶん\n法\s*\nぽう\nノート\s*\n|読\s*\nよ\nんで、意')


def body(page):
    m = RE_HEADER.search(page)
    return page[m.end():] if m else page


def script_pages(text):
    pages = text.split('==== page ')[1:]
    start = None
    for i, p in enumerate(pages):
        if re.search(r'解\s*スクリプト', p) and RE_ID.search(body(p)):
            start = i
            break
    if start is None:
        return []
    out = []
    for p in pages[start:]:
        b = body(p)
        if out and (RE_STOP.search(b[:400]) or re.search(r'ひらがなのことば|カタカナのことば', b) or (b.count('：') < 2 and not RE_ID.search(b))):
            break
        out.append(p)
    return out


RE_TAIL = re.compile(f'(?:[{KANJI}]+|[0-9０-９,]+|[A-Za-z]+)$')
RE_DIGITS = re.compile(r'^[0-9０-９]+')


class Line:
    def __init__(self, s):
        self.segs = [[s, None]]
        self.digit = False

    @property
    def plain(self):
        return ''.join(s for s, _ in self.segs)

    def markup(self):
        return ''.join(f'{{{s}|{r}}}' if r else s for s, r in self.segs)

    def add_ruby(self, reading):
        last = self.segs[-1]
        if last[1] is not None:
            # chữ Hán của từ trước đã có ruby: đọc tiếp của cùng một từ ghép
            last[1] += reading
            self.digit = False
            return True
        m = RE_TAIL.search(last[0])
        if not m:
            return False
        run = m.group(0)
        if last[0] == run:
            last[1] = reading
        else:
            last[0] = last[0][: -len(run)]
            self.segs.append([run, reading])
        self.digit = not re.search(f'[{KANJI}]', run)
        return True

    def join(self, s):
        last = self.segs[-1]
        if last[1] is not None:
            if self.digit:
                d = RE_DIGITS.match(s)
                lead = d.group(0) if d else (s[0] if s and re.match(f'[{KANJI}]', s[0]) else '')
            else:
                k = RE_KANJI_START.match(s)
                lead = k.group(0) if k else ''
            last[0] += lead
            s = s[len(lead):]
        self.digit = False
        if s:
            self.segs.append([s, None])


def logical_lines(page):
    raw = page.split('\n')
    # bỏ phần đầu trang (tới dòng "入門　L5 - 19")
    for k, l in enumerate(raw):
        if RE_HEADER.search(l):
            raw = raw[k + 1:]
            break
    lines = []
    join_next = False
    for l in raw:
        s = squash(l)
        if not s or s in ('聴', 'ちょうかい') or re.fullmatch(r'解\s*スクリプト', s) or '©' in s:
            continue
        if is_romaji(s):
            continue
        if lines and not join_next and RE_RUBY.match(s) and lines[-1].add_ruby(s):
            join_next = True
            continue
        if join_next and lines and not RE_ITEM.match(s) and not RE_HEADING.match(s) and not re.match(r'^[ＡＢＣＤA-D]\s*[：:]', s):
            lines[-1].join(s)
            join_next = False
            continue
        join_next = False
        lines.append(Line(s))
    return [(ln.plain, ln.markup()) for ln in lines]


def parse_lesson(book, no, text):
    title, topic = lesson_meta(text)
    acts = []
    act = None
    track = None
    for page in script_pages(text):
        for plain, markup in logical_lines(page):
            h = RE_HEADING.match(plain)
            if h and not RE_ITEM.match(plain):
                act = {'no': int(h.group(1)), 'title': clean_title(h.group(2)), 'tracks': []}
                acts.append(act)
                track = None
                continue
            it = RE_ITEM.match(plain)
            if it:
                if act is None:
                    act = {'no': 0, 'title': '', 'tracks': []}
                    acts.append(act)
                track = {'id': it.group(1), 'to': it.group(2), 'lines': []}
                act['tracks'].append(track)
                rest_plain = it.group(3)
                if rest_plain:
                    last = it.group(2) or it.group(1)
                    rest_mk = markup[markup.find(last) + len(last):].lstrip(' \u3000')
                    add_line(track, rest_plain, rest_mk)
                continue
            if track is None:
                continue
            add_line(track, plain, markup)
    return {'book': book, 'lesson': no, 'title': title, 'topic': topic, 'activities': acts}


def add_line(track, plain, markup):
    sp = RE_SPEAKER.match(plain)
    if sp and len(sp.group(1)) <= 14:
        speaker = sp.group(1).strip().replace('Ａ', 'A').replace('Ｂ', 'B').replace('Ｃ', 'C').replace('Ｄ', 'D')
        body = sp.group(2)
        mk = markup
        # bỏ "tên：" khỏi markup (tên có thể mang ruby)
        idx = max(mk.find('：'), -1)
        if idx < 0:
            idx = mk.find(':')
        mk = mk[idx + 1:].strip()
        if body:
            track['lines'].append({'speaker': speaker, 'text': body, 'ruby': mk})
        else:
            track['lines'].append({'speaker': speaker, 'text': '', 'ruby': ''})
        return
    if track['lines'] and (not track['lines'][-1]['text'] or not re.search(r'[。？！?!）」]$', track['lines'][-1]['text'])):
        track['lines'][-1]['text'] += plain
        track['lines'][-1]['ruby'] += markup
    elif track['lines'] and track['lines'][-1]['speaker'] is not None:
        # câu tiếp theo của cùng người nói
        track['lines'][-1]['text'] += plain
        track['lines'][-1]['ruby'] += markup
    else:
        track['lines'].append({'speaker': None, 'text': plain, 'ruby': markup})



RE_TRAIL = [
    re.compile(r'\d?聞いて言いましょう。.*$'),
    re.compile(r'(?<=[。？！…」）])[^\s。、？！「」…]{2,8}\d$'),
    re.compile(r'(?<=[。？！」])[A-Za-z“”"’\',.?! ]*\b(?:desu|wa|ka|nan|nihongo)\b[A-Za-z“”"’\',.?! ]*$'),
]


def strip_suffix(markup, n):
    """Cắt n ký tự (tính theo chữ thường, không tính ruby) ở cuối markup."""
    segs = re.findall(r'\{([^|{}]*)\|([^{}]*)\}|([^{}]+)', markup)
    out = [[b or c, r or None] for b, r, c in segs]
    while n > 0 and out:
        base, r = out[-1]
        if len(base) <= n:
            n -= len(base)
            out.pop()
        else:
            out[-1][0] = base[: len(base) - n]
            if r:
                out[-1][1] = None
            n = 0
    return ''.join(f'{{{b}|{r}}}' if r else b for b, r in out)


def clean_line(ln):
    for rx in RE_TRAIL:
        m = rx.search(ln['text'])
        if m and m.start() > 0:
            n = len(ln['text']) - m.start()
            ln['text'] = ln['text'][: m.start()]
            ln['ruby'] = strip_suffix(ln['ruby'], n)
    t = ln['text']
    if not t or re.fullmatch(r'[^\s。、？！]{2,8}\d|\d{2}-\d{2}.*', t):
        return False
    letters = len(re.findall(r'[A-Za-z]', t))
    return letters <= max(6, len(t) * 0.3)


def pdf_text(name):
    """Chữ của cả file PDF, mỗi trang mở đầu bằng "==== page N"."""
    from pypdf import PdfReader
    reader = PdfReader(os.path.join(PDF_DIR, name))
    return '\n'.join(f'==== page {i + 1}\n' + (page.extract_text() or '') for i, page in enumerate(reader.pages))


def load_titles(book):
    titles = {}
    lesson = None
    for raw in pdf_text(f'{book}_contents_jp.pdf').split('\n'):
        m = re.match(r'^第\s*(\d+)課', raw.strip())
        if m:
            lesson = int(m.group(1))
            continue
        m = re.match(r'^(\d)\.\s*(.+)\s(\d{2,3})\s+\S', raw.strip())
        if m and lesson:
            titles[(lesson, int(m.group(1)))] = re.sub(r'(?<=\d) (?=\d)', '', squash(m.group(2)))
    return titles


TITLES = {}


BOOK_INFO = {
    'X': {'code': 'starter', 'name_ja': '入門', 'name_vi': 'Nhập môn', 'cefr': 'A1', 'jlpt': 'N5'},
    'Y': {'code': 'elementary1', 'name_ja': '初級1', 'name_vi': 'Sơ cấp 1', 'cefr': 'A2', 'jlpt': 'N5–N4'},
    'Z': {'code': 'elementary2', 'name_ja': '初級2', 'name_vi': 'Sơ cấp 2', 'cefr': 'A2', 'jlpt': 'N4'},
}


def main():
    vi = json.load(open(VI, encoding='utf-8'))
    by_id = {}
    for f in sorted(os.listdir(AUDIO)):
        m = re.match(r'^([XYZ])_\[(\d{2})-(\d{2})\]_(.+)\.mp3$', f)
        if m:
            by_id[(m.group(1), f'{m.group(2)}-{m.group(3)}')] = f
    lessons = []
    for f in sorted(os.listdir(PDF_DIR)):
        m = re.match(r'^([XYZ])_L(\d{2})\.pdf$', f)
        if not m:
            continue
        book = m.group(1)
        les = parse_lesson(book, int(m.group(2)), pdf_text(f))
        if book not in TITLES:
            TITLES[book] = load_titles(book)
        titles = TITLES[book]
        key = f"{book}{les['lesson']:02d}"
        acts = []
        for a in sorted(les['activities'], key=lambda a: a['no']):
            tracks = []
            for t in a['tracks']:
                file = by_id.get((book, t['id']))
                lines = [ln for ln in t['lines'] if clean_line(ln)]
                if lines and file:
                    tracks.append({'id': t['id'], 'file': file, 'lines': lines})
            if tracks:
                acts.append({
                    'no': a['no'],
                    'title_ja': titles.get((les['lesson'], a['no']), a['title']),
                    'title_vi': vi['activities'][f"{key}-{a['no']}"],
                    'tracks': tracks,
                })
        lessons.append({
            'book': BOOK_INFO[book]['code'],
            'lesson': les['lesson'],
            'topic': (les['lesson'] + 1) // 2,
            'topic_ja': les['topic'],
            'topic_vi': vi['topics'][les['topic']],
            'topic_mark': vi['topic_marks'][les['topic']],
            'title_ja': les['title'],
            'title_vi': vi['lessons'][key],
            'activities': acts,
        })
    data = {
        'source': {
            'title': '『いろどり 生活の日本語』',
            'publisher': '国際交流基金 (The Japan Foundation)',
            'url': 'https://www.irodori.jpf.go.jp/',
            'note': 'Âm thanh và lời thoại (聴解スクリプト) của giáo trình; dùng phi thương mại cho việc học theo hướng dẫn sử dụng của 国際交流基金.',
        },
        'books': [{'key': k, **v} for k, v in BOOK_INFO.items()],
        'lessons': lessons,
    }
    with open(OUT, 'w', encoding='utf-8') as out:
        json.dump(data, out, ensure_ascii=False, indent=1)
        out.write('\n')


main()
