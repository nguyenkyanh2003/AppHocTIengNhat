/// Một mục của chính sách riêng tư: tiêu đề và các đoạn.
class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

/// Chính sách riêng tư, một nguồn cho cả màn trong app lẫn `web/privacy.html`
/// (trang công khai cần cho cửa hàng ứng dụng). `test/privacy_policy_test.dart`
/// giữ hai bản khớp chữ với nhau.
///
/// Mỗi câu ở đây phải đúng với code đang chạy: đổi cách lưu dữ liệu thì sửa câu
/// tương ứng và đổi [updated].
abstract final class PrivacyPolicy {
  static const updated = '20/12/2026';

  static const intro = 'Trang này nói rõ ứng dụng lưu những gì về bạn, lưu ở đâu, giữ bao lâu và cách bạn '
      'tự xoá. Ứng dụng là sản phẩm của một đồ án tốt nghiệp, không chạy quảng cáo và không bán dữ liệu.';

  static const sections = [
    PolicySection('Thông tin bạn cung cấp', [
      'Khi đăng ký: tên đăng nhập, họ tên, email, trình độ và mật khẩu. Mật khẩu chỉ được lưu ở dạng băm '
          '(bcrypt) nên không ai đọc lại được, kể cả quản trị viên.',
      'Nếu bạn vào bằng Google: ứng dụng nhận từ Google họ tên, email và mã định danh tài khoản Google của bạn '
          'để tạo hoặc tìm đúng tài khoản, và không cần mật khẩu. Ứng dụng không nhận mật khẩu Google, danh bạ, '
          'thư hay tệp nào.',
      'Nếu bạn tự điền trong Hồ sơ: số điện thoại, địa chỉ, giới tính, ngày sinh và ảnh đại diện.',
      'Nội dung bạn tự viết: sổ tay, bộ thẻ ghi nhớ, cột mốc học tập, báo lỗi và góp ý, yêu cầu đăng ký gói.',
    ]),
    PolicySection('Dữ liệu sinh ra khi bạn học', [
      'Tiến độ bài học, lịch ôn tập, kết quả bài tập, bài nghe và thi thử, điểm kinh nghiệm, chuỗi ngày học, '
          'huy hiệu và nhật ký hoạt động học.',
      'Cài đặt của bạn: thông báo, âm thanh, rung và giao diện sáng tối.',
      'Phiên đăng nhập: mỗi thiết bị một phiên, chỉ lưu bản băm của mã phiên cùng thời hạn. Cơ sở dữ liệu '
          'không lưu địa chỉ IP hay thông tin thiết bị; máy chủ chỉ giữ địa chỉ IP trong bộ nhớ tạm 15 phút '
          'để chặn việc đoán mật khẩu.',
    ]),
    PolicySection('Lưu ở đâu', [
      'Tài khoản và dữ liệu học lưu trong cơ sở dữ liệu MongoDB Atlas (dịch vụ đám mây). Ảnh đại diện lưu '
          'trên máy chủ của ứng dụng.',
      'Trên máy của bạn, ứng dụng giữ mã đăng nhập trong kho bảo mật của thiết bị hoặc trình duyệt, bản sao '
          'dữ liệu đã tải để học khi mất mạng và bài thi thử đang làm dở (tối đa 7 ngày). Đăng xuất là xoá '
          'các dữ liệu này.',
      'Tiến độ bảng chữ cái, mẹo nhớ kanji và các chặng ôn của lộ trình chỉ lưu trên máy, riêng theo từng '
          'tài khoản, và bị xoá khỏi máy khi bạn xoá tài khoản trên máy đó.',
      'Học thử bảng chữ cái khi chưa đăng nhập thì tiến độ cũng chỉ nằm trên máy, và được chuyển vào tài khoản '
          'đăng nhập đầu tiên trên máy đó sau khi học thử.',
    ]),
    PolicySection('Ai thấy dữ liệu của bạn', [
      'Ứng dụng không bán dữ liệu, không chạy quảng cáo và không dùng công cụ phân tích hay theo dõi nào.',
      'Người học khác thấy họ tên, tên đăng nhập, ảnh đại diện, điểm kinh nghiệm và chuỗi ngày của bạn trên '
          'bảng xếp hạng.',
      'Quản trị viên thấy hồ sơ, điểm kinh nghiệm và chuỗi ngày của bạn, cùng các báo lỗi và yêu cầu đăng ký '
          'gói bạn gửi, để vận hành ứng dụng và trả lời bạn.',
      'Thư đặt lại mật khẩu được gửi qua Gmail, nên Google xử lý địa chỉ email của bạn khi gửi thư đó.',
      'Khi bạn bấm đăng nhập bằng Google, Google biết bạn đang vào ứng dụng này. Bản web tải nút đăng nhập từ '
          'máy chủ của Google (accounts.google.com) mỗi lần mở trang, nên Google thấy địa chỉ IP của bạn lúc tải.',
      'Phông chữ được đóng gói sẵn trong ứng dụng. Bản web tải bộ vẽ đồ hoạ từ máy chủ của Google '
          '(gstatic.com), và chỉ khi gặp ký tự mà phông có sẵn không có mới tải thêm phông dự phòng từ đó, '
          'nên Google thấy địa chỉ IP của bạn lúc tải.',
      'Phát âm tiếng Nhật dùng bộ đọc văn bản của thiết bị hoặc trình duyệt. Một số trình duyệt gửi đoạn '
          'chữ cần đọc lên máy chủ của hãng; đoạn chữ đó chỉ là từ tiếng Nhật đang học.',
    ]),
    PolicySection('Giữ bao lâu', [
      'Dữ liệu được giữ cho tới khi bạn xoá tài khoản.',
      'Phiên đăng nhập hết hạn sau 30 ngày không dùng và tự bị xoá khỏi cơ sở dữ liệu.',
    ]),
    PolicySection('Quyền của bạn', [
      'Xem và sửa thông tin của bạn ở mục Hồ sơ.',
      'Tải bản sao dữ liệu học ở mục Xuất dữ liệu.',
      'Xoá tài khoản ở Cài đặt, mục Xoá tài khoản: tài khoản và mọi dữ liệu nói trên bị xoá ngay khỏi cơ sở '
          'dữ liệu và không khôi phục được. Bản sao lưu cơ sở dữ liệu do quản trị viên tạo trước khi nâng cấp '
          'dữ liệu, nếu có, vẫn giữ dữ liệu cũ cho tới khi bản sao lưu đó bị xoá.',
    ]),
    PolicySection('Liên hệ', [
      'Câu hỏi về dữ liệu của bạn gửi qua mục Báo lỗi trong ứng dụng. Quản trị viên trả lời ngay trong báo cáo '
          'đó, bạn xem lại ở thẻ Báo cáo của tôi.',
    ]),
  ];
}
