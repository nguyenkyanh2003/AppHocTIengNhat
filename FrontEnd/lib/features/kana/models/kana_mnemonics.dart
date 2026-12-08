/// Mẹo nhớ mặt chữ: một hình ảnh gắn hình dáng chữ với âm đọc, ưu tiên một từ
/// tiếng Việt có âm gần giống. Chỉ cần đủ để lần sau nhìn chữ là bật ra âm;
/// thuộc rồi thì mẹo tự quên đi.
library;

const Map<String, String> _hiragana = {
  'あ': 'Một nét ngang, một nét dọc xuyên qua và một vòng lớn: người ôm cái bụng tròn kêu “A, no quá!”.',
  'い': 'Hai nét đứng cạnh nhau như hai que tăm. Hai que, một âm “i” ngắn.',
  'う': 'Chấm nhỏ trên đầu và cái miệng cong chu ra: đang kêu “u” vì ngạc nhiên.',
  'え': 'Chấm trên đầu, thân gập khúc như con én (e) đang chao cánh.',
  'お': 'Giống あ nhưng có thêm giọt mồ hôi bên phải: “Ô!” — chạy mệt quá.',
  'か': 'Lưỡi dao có móc và một vết cắt bên cạnh: dao đang làm cá (ka).',
  'き': 'Hai răng cưa trên một thân: chiếc chìa khoá (key — ki).',
  'く': 'Cái mỏ mở ra kêu “cu cu” (ku).',
  'け': 'Một cột bên trái và một cây thước bên phải: cây thước kẻ (ke).',
  'こ': 'Hai nét ngang song song như đôi đũa nằm trên bàn cổ (ko).',
  'さ': 'Giống き nhưng chỉ một nét ngang: chiếc sào (sa) cắm nghiêng xuống đất.',
  'し': 'Một lưỡi câu cong lên: “xi” (shi) — xiên được con cá.',
  'す': 'Sợi dây có một vòng xoắn ở giữa, như cuộn chỉ của bà đang se sợi (su).',
  'せ': 'Thân dài có hai chân và cái càng: chiếc xe (se) chở hàng.',
  'そ': 'Ngoằn ngoèo như con sóng (so) đánh vào bờ.',
  'た': 'Bên trái như chữ “t”, bên phải như chữ “a” nhỏ: ghép lại là “ta”.',
  'ち': 'Như cái cân treo, phía dưới móc một cục chì (chi).',
  'つ': 'Một con sóng lớn uốn cong: sóng thần “tsunami” (tsu).',
  'て': 'Nét ngang rồi cong xuống như cánh tay đưa ra cầm đồ: “tê” tay (te).',
  'と': 'Cái thìa dựng nghiêng trong cái tô (to).',
  'な': 'Chữ thập nghiêng và một sợi dây thắt nút: buộc quả na (na) treo lên cành.',
  'に': 'Một nét đứng và hai nét ngang. Hai nét ngang — “ni” cũng là số 2 trong tiếng Nhật.',
  'ぬ': 'Sợi mì quấn hai vòng, cuối có cái nút (nu) thắt lại.',
  'ね': 'Giống ぬ nhưng đuôi cuộn tròn như con mèo (neko — ne) cuộn đuôi ngủ.',
  'の': 'Một vòng xoáy như biển báo cấm: “No!”.',
  'は': 'Một cột và một người đang cười ngả nghiêng “ha ha”.',
  'ひ': 'Một nụ cười rộng tới mang tai: “hi hi”.',
  'ふ': 'Khuôn mặt phồng má thổi phù phù (fu).',
  'へ': 'Một đỉnh núi nhọn: mùa hè (he) leo núi.',
  'ほ': 'Giống は có thêm một nét ngang trên đầu: hai người khoác vai hò (ho) reo.',
  'ま': 'Hai nét ngang, một nét dọc cuộn vòng ở chân: con ma (ma) đeo thòng lọng.',
  'み': 'Sợi mì (mi) cuộn một vòng và vắt đuôi ra ngoài.',
  'む': 'Con bò có sừng (chấm bên phải) kêu “mù” (mu).',
  'め': 'Như ぬ nhưng không có nút: con mắt (“me” là mắt trong tiếng Nhật) nhìn nghiêng.',
  'も': 'Lưỡi câu móc ngược với hai nét ngang: mắc thêm mồi (mo).',
  'や': 'Một mũi tên lao đi: “ya” là mũi tên trong tiếng Nhật.',
  'ゆ': 'Một bồn tắm có vách ngăn: “yu” là nước nóng, như ở suối nước nóng.',
  'よ': 'Một sợi dây thả xuống với quả bóng ở đầu: quả yo-yo.',
  'ら': 'Một chấm và thân cong: người cúi mình bước ra (ra) cửa.',
  'り': 'Hai cây lau sậy rì rào (ri) trong gió.',
  'る': 'Như ろ nhưng cuối có vòng xoay: con đường có vòng xuyến — ru xe một vòng.',
  'れ': 'Nét đứng và nét gập rồi chạy thẳng: con đường rẽ (re) ngoặt sang phải.',
  'ろ': 'Như số 3 không khép vòng: cái rổ (ro) có quai.',
  'わ': 'Như ね nhưng đuôi khép tròn: em bé khóc “oa” (wa) cuộn tròn.',
  'を': 'Người dang tay rồi khom lưng: “ô” (wo) cúi chào. Chỉ dùng làm trợ từ.',
  'ん': 'Như chữ “n” viết tay có đuôi vểnh lên: âm “n” ngân ở cuối từ.',
};

const Map<String, String> _katakana = {
  'ア': 'Một lá cờ phất lên trên cán: “A!” — thấy cờ rồi.',
  'イ': 'Một người đứng nghiêng (như bộ nhân 亻) — chỉ một mình “i”.',
  'ウ': 'Chấm trên đầu và mái nhà che: căn nhà có ống khói phả “u”.',
  'エ': 'Thanh thép chữ I nằm ngang: cái ê-tô (e) kẹp hai đầu.',
  'オ': 'Một người dang tay chạy, bên cạnh là vệt gió: “Ô!” (o) chạy nhanh quá.',
  'カ': 'Giống か nhưng bỏ vết cắt: con dao làm cá (ka) đã cất đi.',
  'キ': 'Hai răng trên một thân: chìa khoá (ki) đơn giản hơn き.',
  'ク': 'Cái mỏ chim cu (ku) cong xuống.',
  'ケ': 'Thước kẻ (ke) dựng nghiêng có nét ngang làm tay cầm.',
  'コ': 'Một góc hộp vuông mở ra bên trái: cái cốc (ko) nằm nghiêng.',
  'サ': 'Hai cột cắm qua một thanh ngang: cái giá phơi sào (sa).',
  'シ': 'Hai giọt nước bên trái, nét cuối hất từ dưới lên: “xi” (shi) — nước xì lên. Khác ツ ở nét cuối.',
  'ス': 'Người đang chạy, chân sau đá ra: chạy sút (su) bóng.',
  'セ': 'Như せ nhưng gọn hơn: chiếc xe (se) chỉ còn một càng.',
  'ソ': 'Một chấm và một nét dài kéo từ trên xuống: giọt nước rơi xuống sông (so). Khác ン ở hướng nét.',
  'タ': 'Như ク có thêm một nét chéo bên trong: cái túi tạ (ta) căng phồng.',
  'チ': 'Một nét phẩy, một ngang, một móc: chiếc chìa có chì (chi) treo bên dưới.',
  'ツ': 'Hai giọt nước rơi thẳng xuống và một nét dài từ trên xuống: sóng thần tsunami (tsu) đổ ập. Khác シ ở nét cuối.',
  'テ': 'Hai nét ngang và một nét chân: cái tê (te) chặn đường.',
  'ト': 'Một cột và một nhánh nhỏ: cột treo cái tô (to).',
  'ナ': 'Chữ thập nghiêng: cành na (na) chẻ đôi.',
  'ニ': 'Hai nét ngang — “ni” là số 2.',
  'ヌ': 'Một nét gập và một nét chéo cắt qua: nút (nu) thắt chéo.',
  'ネ': 'Một chấm, một ngang gập và hai chân: con mèo (ne) đứng trên hai chân.',
  'ノ': 'Một nét phẩy duy nhất: gạch đi — “No”.',
  'ハ': 'Hai nét tách ra như hai vạch cười “ha”.',
  'ヒ': 'Một nét ngang và một nét móc: người nằm cười “hi hi”.',
  'フ': 'Một nét ngang rồi cong xuống: ống thổi phù (fu).',
  'ヘ': 'Giống hệt へ: đỉnh núi mùa hè (he).',
  'ホ': 'Chữ thập có hai chân: hò (ho) dựng cột buồm.',
  'マ': 'Một nét gập và chấm bên dưới: con ma (ma) trùm khăn.',
  'ミ': 'Ba nét chéo: “mi” trong mittsu là ba.',
  'ム': 'Một nét gấp và chấm bên phải: mũi (mu) con bò nhìn nghiêng.',
  'メ': 'Hai nét chéo cắt nhau: dấu X trên mắt (me) khi nháy mắt.',
  'モ': 'Hai nét ngang trên một lưỡi câu: thêm mồi (mo).',
  'ヤ': 'Một nét móc và một nét phẩy: mũi tên (ya) cắm vào bia.',
  'ユ': 'Một chữ U nằm trên đế: bồn tắm nước nóng (yu).',
  'ヨ': 'Ba nét ngang trong một khung: cái kệ đựng yo-yo (yo).',
  'ラ': 'Một nét ngang trên và một móc dưới: mở cửa ra (ra).',
  'リ': 'Giống り: hai cây lau rì rào (ri).',
  'ル': 'Hai chân, chân phải hất lên: dáng đi ru (ru) nhẹ.',
  'レ': 'Một nét đứng gập lên phải: đường rẽ (re).',
  'ロ': 'Một khung vuông như cái miệng 口: cái rổ (ro) vuông.',
  'ワ': 'Như ウ không có chấm: miệng em bé há ra khóc “oa” (wa).',
  'ヲ': 'Như ヨ có thêm đuôi: “ô” (wo) — hiếm gặp, dùng làm trợ từ.',
  'ン': 'Một chấm và một nét dài kéo từ dưới lên: âm “n” ngân lên. Khác ソ ở hướng nét.',
};

/// Hàng có âm đục (゛): ka, sa, ta, ha. Âm đục nằm ngay sau chữ gốc trong
/// bảng mã; hàng ha còn âm bán đục (゜) ở sau đó một ô.
const _voicedBases = 'かきくけこさしすせそたちつてとはひふへほ';
const _halfVoicedBases = 'はひふへほ';

String _toHiragana(String character) => String.fromCharCodes(
      character.runes.map((rune) => rune >= 0x30a1 && rune <= 0x30f6 ? rune - 0x60 : rune),
    );

/// Mẹo nhớ cho một ô của bảng chữ cái. Âm đục, âm bán đục và âm ghép không có
/// hình riêng: mẹo chỉ lại chữ gốc để nhớ theo.
String? kanaMnemonic(String character) {
  final own = _hiragana[character] ?? _katakana[character];
  if (own != null) return own;

  final runes = character.runes.toList();
  if (runes.length == 2) {
    final base = String.fromCharCode(runes.first);
    final small = String.fromCharCode(runes.last);
    return 'Chữ $base đi cùng $small viết nhỏ: đọc liền thành một nhịp, không tách hai âm.';
  }
  if (runes.length != 1) return null;

  final hiragana = _toHiragana(character);
  final code = hiragana.runes.single;
  final katakana = character != hiragana;
  String back(int offset) {
    final base = String.fromCharCode(code - offset);
    return katakana ? String.fromCharCodes(base.runes.map((rune) => rune + 0x60)) : base;
  }

  if (_voicedBases.contains(String.fromCharCode(code - 1))) {
    return 'Là ${back(1)} thêm hai nháy (゛): cùng khẩu hình nhưng rung cổ họng, âm thành đục.';
  }
  if (_halfVoicedBases.contains(String.fromCharCode(code - 2))) {
    return 'Là ${back(2)} thêm vòng tròn nhỏ (゜): âm h bật thành p.';
  }
  return null;
}
