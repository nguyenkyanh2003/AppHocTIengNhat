"""Cắt Noto Sans JP còn phần chữ app cần, để đóng gói vào app.

File gốc của Google Fonts nặng 5,7 MB mỗi độ đậm, phần lớn là chữ Hán hiếm.
Bản cắt giữ:

- toàn bộ JIS X 0208 và phần mở rộng của Windows (cp932): hơn 7.000 chữ, đủ
  mọi chữ Hán thường dùng, chữ trong đề JLPT và báo chí;
- 4 chữ Hán thường dụng thêm năm 2010 mà JIS X 0208 không có (𠮟 塡 剝 頰);
- trọn các khối kana, dấu câu CJK, chữ toàn/bán độ rộng, ký hiệu hình học
  (○ △ ×) dùng trong bài tập;
- mọi ký tự ngoài ASCII có trong dữ liệu của repo (BackEnd/data, script nhập
  liệu, code Flutter), để chữ lạ trong nội dung hiện có không rơi ra ngoài.

Chữ nằm ngoài bản cắt vẫn hiện được: Flutter lấy font của hệ thống (Android có
sẵn Noto CJK), bản web tải mảnh font dự phòng khi có mạng.

Chạy lại khi thêm nội dung có chữ Hán hiếm (cần `pip install fonttools`):

    python tool/subset_noto_sans_jp.py <thư mục chứa NotoSansJP-Medium.ttf và NotoSansJP-Bold.ttf gốc>

File gốc là đúng file gói google_fonts tải lúc chạy (cùng mã băm):
https://fonts.gstatic.com/s/a/c5233cdc5a2901be5503f0d95ff48b4b5170afff6a39f95a076520cb73f17860.ttf (Medium)
https://fonts.gstatic.com/s/a/eee16e4913b766be0eb7b9a02cd6ec3daf27292ca0ddf194cae01279aac1c9d0.ttf (Bold)
"""

import pathlib
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

FRONTEND = pathlib.Path(__file__).resolve().parent.parent
REPO = FRONTEND.parent
OUTPUT = FRONTEND / 'assets' / 'google_fonts'
WEIGHTS = ['Medium', 'Bold']

# Khối Unicode giữ trọn.
RANGES = [
    (0x0020, 0x007E),  # ASCII
    (0x00A0, 0x017F),  # Latin-1, Latin mở rộng A
    (0x2000, 0x206F),  # dấu câu chung: … ‥ — ※
    (0x2100, 0x214F),  # ký hiệu dạng chữ: ℃ №
    (0x2190, 0x21FF),  # mũi tên
    (0x2200, 0x22FF),  # ký hiệu toán
    (0x2460, 0x24FF),  # số khoanh tròn ①
    (0x2500, 0x257F),  # kẻ khung
    (0x25A0, 0x25FF),  # hình học ○ △ □
    (0x2600, 0x26FF),  # ký hiệu ★ ♪
    (0x3000, 0x303F),  # dấu câu CJK 、。「」々〆
    (0x3040, 0x309F),  # hiragana
    (0x30A0, 0x30FF),  # katakana
    (0x31F0, 0x31FF),  # katakana phiên âm mở rộng
    (0x3200, 0x33FF),  # chữ khoanh, đơn vị ㈱ ㌔
    (0xFF00, 0xFFEF),  # toàn/bán độ rộng
]

JOYO_OUTSIDE_JIS_X_0208 = '𠮟塡剝頰'

# Thư mục và đuôi file chứa chữ hiện ra trong app.
SOURCES = [
    (REPO / 'BackEnd' / 'data', {'.json', '.csv', '.md', '.txt', '.js'}),
    (REPO / 'BackEnd' / 'scripts', {'.js', '.json', '.py'}),
    (REPO / 'BackEnd' / 'src', {'.js'}),
    (FRONTEND / 'lib', {'.dart'}),
    (FRONTEND / 'assets', {'.json'}),
]


def double_byte_charset(codec):
    """Mọi ký tự mã hoá được bằng hai byte trong [codec]."""
    chars = set()
    for lead in range(0x81, 0xFF):
        for trail in range(0x40, 0xFF):
            try:
                chars.update(bytes([lead, trail]).decode(codec))
            except UnicodeDecodeError:
                pass
    return chars


def repository_characters():
    chars = set()
    for root, suffixes in SOURCES:
        for path in root.rglob('*'):
            if path.suffix.lower() not in suffixes or not path.is_file():
                continue
            text = path.read_text(encoding='utf-8', errors='ignore')
            chars.update(ch for ch in text if ord(ch) > 0x7E)
    return chars


def wanted_characters(in_repository):
    chars = set(in_repository)
    for start, end in RANGES:
        chars.update(chr(code) for code in range(start, end + 1))
    chars |= double_byte_charset('euc_jp') | double_byte_charset('cp932')
    chars.update(JOYO_OUTSIDE_JIS_X_0208)
    return chars


def main(source_dir):
    in_repository = repository_characters()
    unicodes = sorted(ord(ch) for ch in wanted_characters(in_repository))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for weight in WEIGHTS:
        source = pathlib.Path(source_dir) / f'NotoSansJP-{weight}.ttf'
        font = TTFont(source)
        options = subset.Options()
        options.layout_features = ['*']  # giữ palt, vert, ccmp... cho glyph còn lại
        options.name_IDs = ['*']
        options.name_languages = ['*']
        options.notdef_outline = True
        options.glyph_names = False
        subsetter = subset.Subsetter(options)
        subsetter.populate(unicodes=unicodes)
        subsetter.subset(font)
        target = OUTPUT / source.name
        font.save(target)
        covered = len(font.getBestCmap())
        print(f'{target.relative_to(FRONTEND)}: {target.stat().st_size / 1e6:.2f} MB, {covered} ký tự')

    # Chữ trong repo mà font gốc cũng không có (emoji, chữ Việt...) thì bỏ qua;
    # chỉ báo chữ Nhật/Hán bị rơi để biết đường thêm vào.
    full = TTFont(pathlib.Path(source_dir) / f'NotoSansJP-{WEIGHTS[0]}.ttf').getBestCmap()
    kept = TTFont(OUTPUT / f'NotoSansJP-{WEIGHTS[0]}.ttf').getBestCmap()
    missing = [chr(code) for code in full if code not in kept and chr(code) in in_repository]
    print('Chữ có trong nội dung mà bản cắt thiếu:', ''.join(missing) or 'không có')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
