/// Một nguồn nội dung của app và điều kiện dùng nó.
class ContentCredit {
  const ContentCredit({required this.what, required this.source, this.terms});

  /// Phần nội dung lấy từ nguồn này.
  final String what;
  final String source;

  /// Giấy phép hoặc điều kiện sử dụng, nếu nguồn có ghi.
  final String? terms;
}

/// Nguồn nội dung, ghi theo yêu cầu của từng giấy phép. Khớp mục nguồn dữ liệu
/// trong README; thêm nguồn mới thì ghi cả hai chỗ.
///
/// Giáo trình Minna no Nihongo, Mimikara Oboeru và いろどり không cho dùng thương
/// mại: app chỉ dùng được chúng khi còn miễn phí.
const contentCredits = [
  ContentCredit(
    what: 'Video và lời thoại 40 bài học tình huống',
    source: 'つながるひろがる にほんごでのくらし (文部科学省)',
    terms: 'Ghi nguồn theo quy ước sử dụng của trang',
  ),
  ContentCredit(
    what: 'Âm thanh và lời thoại bài nghe',
    source: 'いろどり 生活の日本語 (© The Japan Foundation)',
    terms: 'Dùng cho giáo dục phi thương mại, có ghi nguồn',
  ),
  ContentCredit(
    what: 'Danh sách từ vựng N5–N4',
    source: 'Giáo trình Minna no Nihongo I và II',
  ),
  ContentCredit(
    what: 'Danh sách từ vựng N3–N1',
    source: 'Giáo trình Mimikara Oboeru Goi Training (耳から覚える 語彙トレーニング)',
  ),
  ContentCredit(
    what: 'Âm đọc, nghĩa tiếng Anh, số nét và bộ thủ của kanji',
    source: 'KANJIDIC2, Electronic Dictionary Research and Development Group',
    terms: 'Giấy phép EDRDG, có ghi nguồn',
  ),
  ContentCredit(
    what: 'Thứ tự nét của kanji và kana',
    source: 'KanjiVG (© Ulrich Apel)',
    terms: 'CC BY-SA 3.0',
  ),
  ContentCredit(
    what: 'Cấp JLPT của kanji',
    source: 'Danh sách của Jonathan Waller (tanos.co.uk)',
  ),
  ContentCredit(
    what: 'Một phần câu ví dụ',
    source: 'Tatoeba (tatoeba.org)',
    terms: 'CC BY 2.0 FR',
  ),
  ContentCredit(
    what: 'Bài đọc và ảnh minh hoạ ở mục Tin tức',
    source: 'Do AI soạn và tạo để luyện đọc, không phải tin thật',
  ),
  ContentCredit(
    what: 'Ngữ pháp, đề luyện thi JLPT, nghĩa tiếng Việt và âm Hán Việt của kanji',
    source: 'Soạn riêng cho ứng dụng',
  ),
  ContentCredit(
    what: 'Phông chữ Nunito Sans và Noto Sans JP',
    source: 'Google Fonts, đóng gói sẵn trong ứng dụng',
    terms: 'SIL Open Font License 1.1',
  ),
];
