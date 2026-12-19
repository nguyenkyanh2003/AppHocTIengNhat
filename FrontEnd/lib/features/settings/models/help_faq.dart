class FAQItem {
  final String question;
  final String answer;

  FAQItem({
    required this.question,
    required this.answer,
  });
}

/// Câu trả lời phải đúng với app đang chạy: số XP chép từ bảng XP của backend
/// (`streak-policy.js`), đường đi theo đúng tên tab và tên ô hiện trên màn. Bản
/// cũ hứa "10 XP mỗi ngày giữ streak", "Cài đặt > Chế độ Offline", "Liên hệ hỗ
/// trợ" — không cái nào có thật.
final List<FAQItem> helpFaqItems = [
  FAQItem(
    question: 'Nên bắt đầu học từ đâu?',
    answer:
        'Mở tab Học tập > Lộ trình. Lộ trình xếp bài theo đúng thứ tự từ N5, bài nào xong được đánh dấu, bài nên học tiếp nằm ở đầu. '
        'Chưa đọc được Hiragana thì bắt đầu ở bước "Bảng chữ cái" ngay trước Bài 1 của N5. Mỗi ngày 15–30 phút là đủ để tiến đều.',
  ),
  FAQItem(
    question: 'Chuỗi ngày được tính thế nào?',
    answer:
        'Chuỗi ngày là số ngày liên tiếp bạn có học. Một ngày được tính khi có ít nhất một hoạt động học: ôn thẻ, học một bước trong bài, làm bài tập, bài nghe hoặc đề JLPT. '
        'Chỉ đăng nhập hay mở bài thì chưa tính.\n\n'
        'Lỡ một ngày mà còn băng bảo vệ thì băng tự che ngày đó, chuỗi giữ nguyên. Hết băng thì chuỗi bắt đầu lại. '
        'Bạn được tặng một băng ở các mốc 7, 14, 30, 50, 100 và 365 ngày, giữ được tối đa 2 băng.',
  ),
  FAQItem(
    question: 'XP là gì, nhận XP thế nào?',
    answer:
        'XP ghi lại việc học thật:\n'
        '• Ôn một thẻ đến hạn: 2 XP\n'
        '• Học một bước trong bài: 2 XP; học xong cả bài: 20 XP\n'
        '• Bài tập hoặc bài nghe: 10 XP nếu đạt, 5 XP nếu chưa đạt. Mỗi bài cho tối đa 10 XP, làm lại không cộng thêm.\n'
        '• Đề JLPT: 20 XP mỗi đề\n'
        '• Xong cả ba nhiệm vụ trong ngày: 20 XP\n'
        '• Huy hiệu thành tích: số XP ghi trên từng huy hiệu\n\n'
        'Đăng nhập hay mở bài không có XP. Cứ 100 XP là lên một cấp.',
  ),
  FAQItem(
    question: 'Ôn từ vựng và Kanji thế nào cho nhớ lâu?',
    answer:
        'Vào tab Ôn tập > Ôn tập hôm nay. Từ và chữ bạn đã học sẽ quay lại đúng lúc sắp quên: nhớ thì thẻ lên hộp và lâu hơn mới gặp lại, '
        'quên thì thẻ về hộp đầu để ôn sớm. Câu làm sai ở Bài tập cũng ôn được: bấm "Đưa câu sai vào lịch ôn" ở trang kết quả. Muốn ôn riêng một nhóm từ thì tạo bộ thẻ ở Ôn tập > Bộ thẻ; ghi chú riêng thì dùng Sổ tay.',
  ),
  FAQItem(
    question: 'Học được khi mất mạng không?',
    answer:
        'Được một phần. Vào tab Tài khoản > Ngoại tuyến rồi tải bài học, từ vựng, Kanji, ngữ pháp về máy; khi mất mạng app mở bản đã tải. '
        'Ôn thẻ, làm bài, chuỗi ngày và bảng xếp hạng vẫn cần mạng để lưu kết quả.',
  ),
  FAQItem(
    question: 'Luyện thi JLPT trong app thế nào?',
    answer:
        'Vào tab Học tập > JLPT:\n'
        '• Làm đề thi thử có giờ; đang làm mà thoát thì đáp án được giữ để làm tiếp\n'
        '• Luyện riêng từng phần: từ vựng, ngữ pháp, đọc, nghe\n'
        '• Xem điểm từng phần của lần thi gần nhất ở tab Tiến độ để biết phần nào còn yếu\n\n'
        'Nên bắt đầu luyện đề ít nhất 3–6 tháng trước kỳ thi.',
  ),
  FAQItem(
    question: 'Luyện nghe trong app hoạt động thế nào?',
    answer:
        'Vào tab Học tập > Luyện nghe rồi chọn trình độ và chủ đề. Mỗi bài nghe là một đoạn hội thoại thật theo tình huống:\n'
        '• Xem trước từ vựng của bài\n'
        '• Nghe cả đoạn, rồi trả lời câu hỏi: ý chính, câu nghe được, nghĩa của câu, điền từ, câu đáp phù hợp, ai đang nói\n'
        '• Câu nào cũng nghe lại và nghe chậm được\n'
        '• Nộp bài để xem lời thoại, nghe lại từng câu và nhận XP như bài tập',
  ),
  FAQItem(
    question: 'Gặp lỗi khi dùng app thì làm gì?',
    answer:
        'Thử lần lượt:\n'
        '1. Kéo màn xuống để tải lại, hoặc bấm Thử lại ở khối báo lỗi\n'
        '2. Kiểm tra kết nối mạng\n'
        '3. Đóng hẳn app rồi mở lại\n\n'
        'Vẫn lỗi thì gửi "Báo lỗi" ở mục bên dưới, ghi màn đang mở và việc vừa làm.',
  ),
];
