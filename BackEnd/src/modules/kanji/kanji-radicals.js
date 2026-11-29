/**
 * 214 bộ thủ Khang Hy: số thứ tự (trùng `rad_value rad_type="classical"` của
 * KANJIDIC2, lưu ở `Kanji.radical`), chữ bộ, tên Hán Việt và nghĩa.
 *
 * Bộ thủ là cách chia nhóm Kanji tự nhiên nhất cho người Việt: tên bộ đã là
 * âm Hán Việt quen thuộc (Thủy, Mộc, Nhân...), và các chữ cùng bộ thường cùng
 * một trường nghĩa (bộ Thủy: biển, sông, uống...). `variant` là dạng bộ khi
 * đứng làm thành phần (氵 của 水, 亻 của 人).
 */
const TABLE = [
  ['一', 'Nhất', 'số một'], ['丨', 'Cổn', 'nét sổ'], ['丶', 'Chủ', 'điểm, chấm'], ['丿', 'Phiệt', 'nét phẩy'],
  ['乙', 'Ất', 'can Ất'], ['亅', 'Quyết', 'nét móc'], ['二', 'Nhị', 'số hai'], ['亠', 'Đầu', 'nắp đậy'],
  ['人', 'Nhân', 'người', '亻'], ['儿', 'Nhân (đi)', 'người đi'], ['入', 'Nhập', 'vào'], ['八', 'Bát', 'số tám'],
  ['冂', 'Quynh', 'vùng biên giới'], ['冖', 'Mịch', 'trùm khăn'], ['冫', 'Băng', 'nước đá'], ['几', 'Kỷ', 'ghế dựa'],
  ['凵', 'Khảm', 'há miệng'], ['刀', 'Đao', 'con dao', '刂'], ['力', 'Lực', 'sức mạnh'], ['勹', 'Bao', 'bao bọc'],
  ['匕', 'Chủy', 'cái thìa'], ['匚', 'Phương', 'tủ đựng'], ['匸', 'Hệ', 'che đậy'], ['十', 'Thập', 'số mười'],
  ['卜', 'Bốc', 'xem bói'], ['卩', 'Tiết', 'đốt tre'], ['厂', 'Hán', 'sườn núi'], ['厶', 'Khư', 'riêng tư'],
  ['又', 'Hựu', 'lại nữa'], ['口', 'Khẩu', 'cái miệng'], ['囗', 'Vi', 'vây quanh'], ['土', 'Thổ', 'đất'],
  ['士', 'Sĩ', 'kẻ sĩ'], ['夂', 'Truy', 'đến sau'], ['夊', 'Tuy', 'đi chậm'], ['夕', 'Tịch', 'buổi tối'],
  ['大', 'Đại', 'to lớn'], ['女', 'Nữ', 'phụ nữ'], ['子', 'Tử', 'con'], ['宀', 'Miên', 'mái nhà'],
  ['寸', 'Thốn', 'tấc'], ['小', 'Tiểu', 'nhỏ bé'], ['尢', 'Uông', 'yếu đuối'], ['尸', 'Thi', 'xác chết'],
  ['屮', 'Triệt', 'mầm non'], ['山', 'Sơn', 'núi'], ['巛', 'Xuyên', 'sông', '川'], ['工', 'Công', 'người thợ'],
  ['己', 'Kỷ', 'bản thân'], ['巾', 'Cân', 'cái khăn'], ['干', 'Can', 'thiên can'], ['幺', 'Yêu', 'nhỏ nhắn'],
  ['广', 'Nghiễm', 'mái hiên'], ['廴', 'Dẫn', 'bước dài'], ['廾', 'Củng', 'chắp tay'], ['弋', 'Dặc', 'bắn tên'],
  ['弓', 'Cung', 'cái cung'], ['彐', 'Kệ', 'đầu con nhím'], ['彡', 'Sam', 'lông tóc dài'], ['彳', 'Xích', 'bước chân'],
  ['心', 'Tâm', 'trái tim', '忄'], ['戈', 'Qua', 'cây giáo'], ['戶', 'Hộ', 'cửa một cánh', '戸'], ['手', 'Thủ', 'tay', '扌'],
  ['支', 'Chi', 'cành nhánh'], ['攴', 'Phộc', 'đánh khẽ', '攵'], ['文', 'Văn', 'văn vẻ'], ['斗', 'Đẩu', 'cái đấu'],
  ['斤', 'Cân', 'cái rìu'], ['方', 'Phương', 'phương hướng'], ['无', 'Vô', 'không'], ['日', 'Nhật', 'mặt trời'],
  ['曰', 'Viết', 'nói rằng'], ['月', 'Nguyệt', 'mặt trăng'], ['木', 'Mộc', 'cây gỗ'], ['欠', 'Khiếm', 'thiếu'],
  ['止', 'Chỉ', 'dừng lại'], ['歹', 'Đãi', 'xấu xa'], ['殳', 'Thù', 'binh khí dài'], ['毋', 'Vô', 'chớ, đừng'],
  ['比', 'Tỷ', 'so sánh'], ['毛', 'Mao', 'lông'], ['氏', 'Thị', 'họ'], ['气', 'Khí', 'hơi nước'],
  ['水', 'Thủy', 'nước', '氵'], ['火', 'Hỏa', 'lửa', '灬'], ['爪', 'Trảo', 'móng vuốt'], ['父', 'Phụ', 'cha'],
  ['爻', 'Hào', 'hào âm dương'], ['爿', 'Tường', 'mảnh gỗ'], ['片', 'Phiến', 'mảnh, tấm'], ['牙', 'Nha', 'răng nanh'],
  ['牛', 'Ngưu', 'con bò', '牜'], ['犬', 'Khuyển', 'con chó', '犭'], ['玄', 'Huyền', 'màu đen huyền'], ['玉', 'Ngọc', 'đá quý', '王'],
  ['瓜', 'Qua', 'quả dưa'], ['瓦', 'Ngõa', 'ngói'], ['甘', 'Cam', 'ngọt'], ['生', 'Sinh', 'sống, sinh ra'],
  ['用', 'Dụng', 'dùng'], ['田', 'Điền', 'ruộng'], ['疋', 'Sơ', 'đơn vị đo vải'], ['疒', 'Nạch', 'bệnh tật'],
  ['癶', 'Bát', 'gạt ngược lại'], ['白', 'Bạch', 'màu trắng'], ['皮', 'Bì', 'da'], ['皿', 'Mãnh', 'bát đĩa'],
  ['目', 'Mục', 'mắt'], ['矛', 'Mâu', 'cây mâu'], ['矢', 'Thỉ', 'mũi tên'], ['石', 'Thạch', 'đá'],
  ['示', 'Thị', 'thần đất', '礻'], ['禸', 'Nhựu', 'vết chân thú'], ['禾', 'Hòa', 'lúa'], ['穴', 'Huyệt', 'hang lỗ'],
  ['立', 'Lập', 'đứng'], ['竹', 'Trúc', 'tre trúc'], ['米', 'Mễ', 'gạo'], ['糸', 'Mịch', 'sợi tơ'],
  ['缶', 'Phẫu', 'đồ sành'], ['网', 'Võng', 'cái lưới'], ['羊', 'Dương', 'con dê'], ['羽', 'Vũ', 'lông vũ'],
  ['老', 'Lão', 'già'], ['而', 'Nhi', 'mà, và'], ['耒', 'Lỗi', 'cái cày'], ['耳', 'Nhĩ', 'tai'],
  ['聿', 'Duật', 'cây bút'], ['肉', 'Nhục', 'thịt', '月'], ['臣', 'Thần', 'bề tôi'], ['自', 'Tự', 'tự mình'],
  ['至', 'Chí', 'đến'], ['臼', 'Cữu', 'cái cối'], ['舌', 'Thiệt', 'cái lưỡi'], ['舛', 'Suyễn', 'sai suyễn'],
  ['舟', 'Chu', 'cái thuyền'], ['艮', 'Cấn', 'quẻ Cấn'], ['色', 'Sắc', 'màu sắc'], ['艸', 'Thảo', 'cỏ', '艹'],
  ['虍', 'Hô', 'vằn hổ'], ['虫', 'Trùng', 'sâu bọ'], ['血', 'Huyết', 'máu'], ['行', 'Hành', 'đi'],
  ['衣', 'Y', 'áo', '衤'], ['襾', 'Á', 'che đậy'], ['見', 'Kiến', 'trông thấy'], ['角', 'Giác', 'cái sừng'],
  ['言', 'Ngôn', 'lời nói', '訁'], ['谷', 'Cốc', 'thung lũng'], ['豆', 'Đậu', 'hạt đậu'], ['豕', 'Thỉ', 'con lợn'],
  ['豸', 'Trĩ', 'loài thú'], ['貝', 'Bối', 'vỏ sò, tiền'], ['赤', 'Xích', 'màu đỏ'], ['走', 'Tẩu', 'chạy'],
  ['足', 'Túc', 'chân'], ['身', 'Thân', 'thân thể'], ['車', 'Xa', 'xe'], ['辛', 'Tân', 'cay đắng'],
  ['辰', 'Thần', 'nhật nguyệt tinh'], ['辵', 'Sước', 'bước đi', '辶'], ['邑', 'Ấp', 'vùng đất', '阝'], ['酉', 'Dậu', 'rượu'],
  ['釆', 'Biện', 'phân biệt'], ['里', 'Lý', 'làng xóm'], ['金', 'Kim', 'kim loại, vàng'], ['長', 'Trường', 'dài'],
  ['門', 'Môn', 'cửa hai cánh'], ['阜', 'Phụ', 'gò đất', '阝'], ['隶', 'Đãi', 'kịp'], ['隹', 'Chuy', 'chim đuôi ngắn'],
  ['雨', 'Vũ', 'mưa'], ['青', 'Thanh', 'màu xanh'], ['非', 'Phi', 'không phải'], ['面', 'Diện', 'mặt'],
  ['革', 'Cách', 'da thuộc'], ['韋', 'Vi', 'da đã thuộc'], ['韭', 'Cửu', 'rau hẹ'], ['音', 'Âm', 'âm thanh'],
  ['頁', 'Hiệt', 'đầu, trang'], ['風', 'Phong', 'gió'], ['飛', 'Phi', 'bay'], ['食', 'Thực', 'ăn', '飠'],
  ['首', 'Thủ', 'cái đầu'], ['香', 'Hương', 'mùi thơm'], ['馬', 'Mã', 'con ngựa'], ['骨', 'Cốt', 'xương'],
  ['高', 'Cao', 'cao'], ['髟', 'Bưu', 'tóc dài'], ['鬥', 'Đấu', 'chiến đấu'], ['鬯', 'Sưởng', 'rượu nếp'],
  ['鬲', 'Cách', 'cái đỉnh'], ['鬼', 'Quỷ', 'con quỷ'], ['魚', 'Ngư', 'con cá'], ['鳥', 'Điểu', 'con chim'],
  ['鹵', 'Lỗ', 'đất mặn'], ['鹿', 'Lộc', 'con hươu'], ['麥', 'Mạch', 'lúa mạch'], ['麻', 'Ma', 'cây gai'],
  ['黃', 'Hoàng', 'màu vàng'], ['黍', 'Thử', 'lúa nếp'], ['黑', 'Hắc', 'màu đen'], ['黹', 'Chỉ', 'may vá'],
  ['黽', 'Mãnh', 'con ếch'], ['鼎', 'Đỉnh', 'cái đỉnh'], ['鼓', 'Cổ', 'cái trống'], ['鼠', 'Thử', 'con chuột'],
  ['鼻', 'Tỵ', 'cái mũi'], ['齊', 'Tề', 'ngang bằng'], ['齒', 'Xỉ', 'răng'], ['龍', 'Long', 'con rồng'],
  ['龜', 'Quy', 'con rùa'], ['龠', 'Dược', 'sáo ba lỗ'],
];

export const RADICAL_COUNT = TABLE.length;

/** Bộ thủ số [number] (1–214); `null` khi ngoài bảng. */
export const radicalInfo = (number) => {
  const row = Number.isInteger(number) ? TABLE[number - 1] : undefined;
  if (!row) return null;
  const [character, name, meaning, variant] = row;
  return { number, character, name, meaning, ...(variant && { variant }) };
};
