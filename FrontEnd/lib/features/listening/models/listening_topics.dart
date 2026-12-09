/// Ba quyển của giáo trình いろどり, theo thứ tự học (khớp `BOOK_KEYS` ở backend).
const kListeningBooks = <({String code, String nameVi, String nameJa, String level})>[
  (code: 'starter', nameVi: 'Nhập môn', nameJa: '入門', level: 'A1 · N5'),
  (code: 'elementary1', nameVi: 'Sơ cấp 1', nameJa: '初級1', level: 'A2 · N5–N4'),
  (code: 'elementary2', nameVi: 'Sơ cấp 2', nameJa: '初級2', level: 'A2 · N4'),
];

({String code, String nameVi, String nameJa, String level}) listeningBook(String code) =>
    kListeningBooks.firstWhere((book) => book.code == code, orElse: () => kListeningBooks.first);

/// Ghi nguồn âm thanh và lời thoại, hiện ở danh sách và màn kết quả.
const kListeningSource = 'Âm thanh và lời thoại: 『いろどり 生活の日本語』 © 国際交流基金 (The Japan Foundation)';

/// `1:05` cho độ dài một đoạn nghe.
String listeningDuration(Duration duration) {
  final seconds = duration.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
