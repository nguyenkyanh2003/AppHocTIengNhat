<div align="center">

# Mixi

**Ứng dụng hỗ trợ học tiếng Nhật theo tình huống — học bài, luyện từ, ôn thẻ và theo dõi tiến độ trong một vòng lặp khép kín.**

[![CI](https://github.com/nguyenkyanh2003/AppHocTIengNhat/actions/workflows/ci.yml/badge.svg)](https://github.com/nguyenkyanh2003/AppHocTIengNhat/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.29-02569B?logo=flutter&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-22-339933?logo=nodedotjs&logoColor=white)
![Express](https://img.shields.io/badge/Express-5-000000?logo=express&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-8-47A248?logo=mongodb&logoColor=white)

[Tính năng](#tính-năng) · [Bắt đầu](#bắt-đầu) · [Tài khoản demo](#tài-khoản-demo) · [Kiểm thử](#kiểm-thử) · [Triển khai](#phát-hành-và-triển-khai)

</div>

---

Người học tiếng Nhật thường không thiếu tài liệu, mà thiếu một hệ thống: học xong không biết
khi nào nên ôn lại, ôn lại thì không biết ôn gì, và không thấy mình tiến bộ ở đâu.
Mixi dựng lại chặng đường đó thành một vòng lặp — **học bài theo tình huống → làm
bài tập → ôn thẻ đến hạn → nhìn thấy tiến độ và chuỗi ngày học** — thay vì làm thêm một kho
nội dung để tra cứu.

Ứng dụng gồm một client Flutter (Web + Android) và một REST API Node.js/Express chạy trên
MongoDB.

## Tính năng

- **Học theo tình huống** — 20 bài hội thoại đời thường: tự giới thiệu, đi siêu thị, đi tàu,
  đi khám bệnh, phỏng vấn làm thêm, sơ tán khi động đất… Mỗi bài gồm hội thoại song ngữ, từ
  vựng, ngữ pháp và Kanji xuất hiện trong bài.
- **Từ vựng theo bộ** — từ được chia thành bộ nhỏ theo chủ đề và độ khó, kèm cách đọc, ví dụ,
  ngữ cảnh dùng và phân tích chữ Hán; đánh dấu đã học theo từng từ hoặc cả bộ.
- **Kanji và ngữ pháp** — tra cứu theo cấp N5–N1 với âm On/Kun, bộ thủ, mẫu câu và ví dụ.
- **Bài tập và chấm điểm tự động** — trắc nghiệm, điền từ, ghép cặp; chấm ngay sau khi nộp
  kèm giải thích từng câu.
- **Luyện nghe** — 115 bài nghe (455 đoạn) từ giáo trình いろどり 生活の日本語 của Quỹ Giao lưu
  Quốc tế Nhật Bản, chia theo quyển (Nhập môn A1, Sơ cấp 1–2 A2) và 9 chủ đề đời sống mỗi quyển.
  Câu hỏi sinh theo từng đoạn: đoạn có con số thì hỏi số, có tên người thì hỏi ai nói, hội thoại
  nhiều lượt thì hỏi câu mở đầu hay câu đáp; thêm ý chính, nghe câu, điền từ. Mỗi lượt một bộ câu
  khác; nghe lại, nghe chậm từng đoạn; nộp bài để xem lời thoại có furigana và nhận XP.
- **Luyện đề JLPT** — làm đề theo cấu trúc đề thật, tính điểm theo từng phần và lưu kết quả.
- **Flashcard và ôn tập ngắt quãng** — bộ thẻ tự tạo, lồng nhau tới ba tầng (Bài 28 › Từ vựng ›
  Động từ) và học được cả bộ một lượt, hoặc thẻ sinh từ bài học; lịch ôn theo thuật
  toán ngắt quãng để thẻ khó quay lại sớm hơn thẻ đã nhớ. Câu làm sai ở bài tập cũng đưa được vào
  lịch ôn từ trang kết quả.
- **Học thử không cần tài khoản** — bảng chữ cái, luyện mặt chữ và tập viết mở được ngay từ màn
  đăng nhập; tiến độ học thử được chuyển vào tài khoản sau khi đăng nhập.
- **Chuỗi ngày học, huy hiệu, bảng xếp hạng** — mọi hoạt động học đều đi qua một cổng ghi duy
  nhất, nên streak và điểm kinh nghiệm luôn khớp với việc đã làm.
- **Tiến độ và thống kê** — biểu đồ theo ngày, theo kỹ năng và theo cấp độ, kèm mục tiêu cá nhân.
- **Sổ tay và tìm kiếm** — ghi chú riêng cho từ, Kanji hay mẫu ngữ pháp; tìm kiếm chung trên
  toàn bộ nội dung.
- **Chế độ ngoại tuyến** — bài học, từ vựng, Kanji, ngữ pháp, bài tập và tin tức được cache lại
  để dùng tiếp khi mất mạng.
- **Trang quản trị** — quản lý nội dung và người dùng, import/export Excel–CSV, xem báo cáo và
  số liệu sử dụng.

## Kiến trúc

```text
┌─────────────────── Flutter client (FrontEnd/) ────────────────────┐
│  screens/ ──► providers/ (ViewState) ──► services/ ──► ApiClient  │
│  Web · Android · cache ngoại tuyến                                │
└───────────────────────────────┬───────────────────────────────────┘
                                │  HTTP + JWT (Bearer)
                                ▼
┌─────────────────── Express API (BackEnd/src/) ────────────────────┐
│  routes ──► controller ──► service ──► repository ──► Mongoose    │
│     │           │             │            │                      │
│     │           │             │            └─ nơi duy nhất query  │
│     │           │             └─ rule nghiệp vụ, ném ApiError     │
│     │           └─ chỉ map HTTP, đọc req.valid                    │
│     └─ path + middleware (auth, validate zod, upload)             │
└───────────────────────────────┬───────────────────────────────────┘
                                ▼
                  ┌──────────────────────────┐
                  │  MongoDB — 26 collection │
                  └──────────────────────────┘
```

Backend chia bốn tầng, gồm 24 module domain và 152 route công khai. Mỗi endpoint khai báo
schema zod và controller chỉ đọc dữ liệu đã validate; lỗi nghiệp vụ ném `ApiError` và được gom
về một middleware duy nhất. Response theo một contract thống nhất: một tài nguyên trả
`{ data }`, danh sách trả `{ data, total }`, có phân trang trả
`{ data, page, limit, total, totalPages }`.

Frontend tổ chức theo feature: mỗi feature tự chứa `screens/`, `widgets/`, `providers/`,
`services/` và `models/`. Màu sắc, khoảng cách và bo góc lấy từ một bộ design token tập trung.

Chi tiết: [system-overview.md](docs/architecture/system-overview.md) ·
[data-model.md](docs/architecture/data-model.md) ·
[API_OVERVIEW.md](docs/api/API_OVERVIEW.md)

## Công nghệ

| Lớp | Công nghệ |
| --- | --- |
| Backend | Node.js 22 · Express 5 · ES Modules |
| Database | MongoDB (Atlas hoặc local) · Mongoose 9 |
| Xác thực | JWT · bcrypt · rate limit cho nhóm route auth |
| Validation | zod — schema theo domain + middleware `validate` |
| Frontend | Flutter 3.29 · Dart 3.7 · Provider · go_router |
| Tiện ích | ExcelJS/xlsx · Multer · Nodemailer · moment-timezone · fl_chart |
| Kiểm thử | `node --test` · `flutter test` · `dart analyze --fatal-infos` |
| CI | GitHub Actions — job Node và job Flutter chạy song song trên mỗi push/PR vào `main` |

## Bắt đầu

### Yêu cầu

- **Node.js 20+** và npm (kiểm chứng với Node.js 22.15.0 / npm 10.9.2)
- **MongoDB** — Atlas hoặc MongoDB Server chạy local
- **Flutter stable**, Dart `>=3.0.0 <4.0.0` (kiểm chứng với Flutter 3.29.3 / Dart 3.7.2)

### 1. Cài đặt backend

```powershell
git clone https://github.com/nguyenkyanh2003/AppHocTIengNhat.git
cd AppHocTIengNhat/BackEnd
npm ci
Copy-Item .env.example .env
```

### 2. Cấu hình `.env`

Điền tối thiểu `MONGODB_URI`, `DB_NAME` và `JWT_SECRET`. Sinh khoá ngẫu nhiên:

```powershell
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

Với MongoDB Atlas, dán connection string và thay `<db_password>` bằng mật khẩu thật, xoá luôn
hai dấu ngoặc nhọn. Không thêm tên database vào path của URI — code chọn database qua
`DB_NAME`. Mật khẩu chứa `@ : / ? # %` phải percent-encode. Nhớ thêm IP hiện tại vào
**Atlas → Network Access**.

### 3. Nạp dữ liệu mẫu

Chạy theo đúng thứ tự — kho từ vựng trước, để bài học trỏ vào từ giáo trình đã có thay vì tạo
bản sao với nghĩa khác; bài học trước nhãn chia bộ, Kanji và bài tập vì chúng gắn vào bài:

```powershell
foreach ($f in 'n5','n4','n3','n2','n1','legacy-lessons') { node scripts/import-vocabulary.js --file "data/vocabulary/$f.csv" }
node scripts/apply-vocabulary-fixes.js     # kiểm file sửa — kho vừa nhập đã gồm mọi dòng sửa, không còn gì để ghi
node scripts/seed-situational-lessons.js   # 40 bài theo tình huống (N5 12, N4 19, N3 9), bài nào cũng có video
node scripts/import-lesson-videos.js --all # gắn 160 video kèm lời thoại của 40 bài, xem mục dưới
node scripts/apply-vocabulary-tags.js      # gắn nhãn chia bộ học cho mọi từ, gồm cả từ của bài tình huống
node scripts/seed-exercises.js             # 120 bài tập mẫu: nghĩa từ, cách đọc, hội thoại của 40 bài
node scripts/seed-kanji.js
node scripts/seed-grammar.js
node scripts/sync-lesson-relations.js
node scripts/seed-jlpt.js                  # đề luyện JLPT
node scripts/import-jlpt-mock.js           # 5 đề luyện tập N5–N1 soạn riêng
node scripts/import-vocab-examples.js --apply   # câu ví dụ cho từ vựng (mục "Nội dung bổ sung")
node scripts/import-vocab-hanviet.js --apply    # âm Hán Việt còn trống, ghép từ kho Kanji
node scripts/import-grammar-catalog.js --apply --relink=N3   # 107 mẫu ngữ pháp N5–N3, gắn vào bài học
node scripts/seedAchievements.js           # danh mục huy hiệu
node scripts/seed-demo.js --bulk=30        # tài khoản demo, lịch sử học 20 ngày, 4 bạn học, huy hiệu
```

Các seeder trên upsert theo khoá tự nhiên (tiêu đề bài, mặt chữ Kanji, tên huy hiệu...) nên
chạy lại không nhân bản dữ liệu và không đổi `_id` — tiến độ học, lịch ôn và lịch sử thi vẫn
trỏ đúng. Bản ghi đã có mà khác nội dung được báo là xung đột và giữ nguyên, trừ khi chạy lại
với `--overwrite`; thêm `--dry-run` để xem trước mà không ghi.

MongoDB tạo database lười nên database chỉ xuất hiện sau khi seeder đầu tiên ghi document.

### Kho từ vựng

| File | Nội dung |
| --- | --- |
| `data/vocabulary/n5.csv`, `n4.csv` | Từ vựng *Minna no Nihongo* I và II; cột `Bài` là bài trong sách (N4: bài 26–50) |
| `data/vocabulary/n3.csv`, `n2.csv`, `n1.csv` | Từ vựng *Mimikara Oboeru Goi* (耳から覚える 語彙トレーニング) N3, N2, N1 |
| `data/vocabulary/legacy-lessons.csv` | 48 từ của các bộ bài chủ đề cũ của app, không thuộc giáo trình; giữ vì đã nằm trong bộ học |
| `scripts/situational-lessons.js` | Từ riêng của 40 bài tình huống, do `seed-situational-lessons.js` tạo |

Nghĩa tiếng Việt, âm Hán Việt và nhóm động từ đi kèm file gốc của từng giáo trình. Các file CSV là
bản chụp kho đang chạy (2026-11-12) sau khi soát: mọi sửa đổi so với file gốc — dòng công cụ nhập
từ chối, ô nhiều dạng viết lọt từ lần nhập cũ, chữ Hán gõ nhầm, Hán Việt thiếu âm — ghi trong
`data/vocabulary-fixes.json` kèm nguồn và lý do. `tests/vocabulary-data.test.js` giữ các file CSV khớp
với file sửa và file nhãn (`data/vocabulary-tags.json`), nên kho dựng lại từ repo ra đúng kho đang chạy.

Mỗi file có cột `Từ vựng, Cách đọc, Nghĩa, Hán Việt, Cấp độ, Bài, Tình huống, Ví dụ, Nghĩa ví dụ`
(UTF-8 có BOM); nhóm động từ ghi cuối cách đọc theo kiểu Minna, vd `おしえます(II)`. Công cụ nhập
upsert theo `(word, hiragana)`: ô trống trong DB được điền, ô khác DB được báo và giữ nguyên trừ khi
có `--overwrite`. Vì vậy:

- sửa nghĩa hay Hán Việt: sửa trong CSV rồi nhập lại file đó với `--overwrite`;
- đổi mặt chữ hay cách đọc (khoá của từ): thêm dòng `rename` vào `vocabulary-fixes.json` rồi chạy
  `apply-vocabulary-fixes.js` — bản ghi giữ `_id` nên thẻ ôn và liên kết bài học không mất — và sửa
  luôn dòng đó trong CSV.

`apply-vocabulary-fixes.js` và `apply-vocabulary-tags.js` chạy lại không ghi gì thêm; script sửa dừng,
không ghi dòng nào, nếu DB khác lúc soát (nghĩa đã bị sửa tay, khoá mới đã là từ khác).

### Kho Kanji JLPT N5–N1

Kho Kanji (khoảng 2.200 chữ, chia theo cấp JLPT và 214 bộ thủ Khang Hy) ghép từ dữ liệu mở:
âm On/Kun, âm Hán Việt, nghĩa tiếng Anh, số nét, độ phổ biến và bộ thủ từ
[KANJIDIC2](https://www.edrdg.org/wiki/index.php/KANJIDIC_Project) (giấy phép EDRDG, ghi nguồn);
cấp JLPT theo danh sách của Jonathan Waller (tanos.co.uk); nét viết từ KanjiVG; từ ví dụ lấy
từ chính kho từ vựng của app. Âm Hán Việt và nghĩa tiếng Việt của N5–N4 soạn tay trong
`BackEnd/data/kanji-vi-n5-n4.json`; N3, N2, N1 (1.960 chữ) soạn tay trong
`BackEnd/data/content/kanji-vi-n{3,2,1}.json`. KANJIDIC2 liệt kê nhiều âm Hán Việt và âm đầu tiên
thường không phải âm thông dụng (戦 "Khuyết", 政 "Chánh"), nên các tệp này ghi âm thông dụng
(Chiến, Chính) và script nghĩa sửa luôn âm nhập máy, đồng thời chuẩn hoá về Unicode NFC.

```powershell
cd BackEnd
node scripts/import-kanji-catalog.js                  # chỉ đọc: tải và in kế hoạch
node scripts/import-kanji-catalog.js --apply          # thêm chữ mới, điền trường còn thiếu
node scripts/import-kanji-catalog.js --levels=N5,N4   # chỉ một số cấp
node scripts/import-kanji-meanings.js [--apply]       # nghĩa tiếng Việt N3–N1
```

Chữ có trong kho mà danh sách JLPT bỏ sót (vd 分) vẫn được điền trường thiếu theo cấp đang lưu.
`import-kanji-meanings.js` chỉ đụng chữ chưa có nghĩa tiếng Việt.

Chữ đã có trong kho (kể cả chữ quản trị viên tự nhập) không bao giờ bị ghi đè, chỉ được điền
trường còn trống.

### Nội dung bổ sung (câu ví dụ, ngữ pháp, đề luyện tập)

Mọi script dưới đây chỉ điền chỗ còn trống, không ghi đè nội dung đã có, và chạy lại an toàn. Dữ
liệu nằm trong `BackEnd/data/content/`.

| Script | Dữ liệu | Ghi chú |
| --- | --- | --- |
| `import-vocab-examples.js [--apply]` | `vocab-examples-authored.json`, `vocab-examples-tatoeba.json` | Câu ví dụ cho từ chưa có: câu soạn tay trước, không có thì câu từ [Tatoeba](https://tatoeba.org) (cặp Nhật–Việt, giấy phép CC BY 2.0 FR) |
| `import-vocab-hanviet.js [--apply]` | kho Kanji | Ghép âm Hán Việt của từ từ âm từng chữ (自転車 → TỰ CHUYỂN XA); từ có chữ ngoài kho hoặc chữ đa âm (二行 → NHỊ HÀNG) lấy âm soạn tay trong `HANVIET_OVERRIDES` |
| `import-grammar-catalog.js [--apply] [--relink=N3]` | `grammar-n5.json`, `grammar-n4.json`, `grammar-n3.json` | 107 mẫu (N5 42, N4 45, N3 20), mỗi mẫu 3 câu ví dụ; gắn vào bài học có lời thoại dùng mẫu đó, mẫu đúng cấp của bài xếp trước (tối đa 6 mẫu/bài). Không có `--apply` thì chỉ in kế hoạch; `--relink=N3` xếp lại ngữ pháp cho bài N3 đã gắn trước đây |
| `import-jlpt-mock.js [--dry-run]` | `jlpt-mock-n{5,4,3,2,1}.json` | Đề luyện tập soạn riêng: Từ vựng, Ngữ pháp, Đọc hiểu, có giải thích tiếng Việt; chưa có phần Nghe |
| `import-jlpt-n5-2024-07.js [--dry-run]` | `jlpt-n5-2024-07.json`, file nghe ở `data/jlpt/n5-2024-07/` (không có trong git) | Đề N5 7/2024 kèm phần Nghe 7/2017, đủ bốn phần; đáp án và giải thích soạn riêng |

### Bài nghe いろどり

Âm thanh và lời thoại lấy từ [『いろどり 生活の日本語』](https://www.irodori.jpf.go.jp/) (© The Japan
Foundation), được dùng miễn phí cho mục đích giáo dục phi thương mại và phải ghi nguồn
([FAQ](https://www.irodori.jpf.go.jp/faq.html)); app ghi nguồn ở danh sách và màn kết quả.

| File | Nội dung |
| --- | --- |
| `data/audio/` | 1.129 file mp3 tải từ trang giáo trình (~640 MB); **không vào git**, triển khai phải chép thư mục này sang máy chủ |
| `data/listening/irodori.json` | Lời thoại có furigana của 455 đoạn, gom theo quyển → bài → hoạt động; API đọc thẳng file này, không cần nhập vào MongoDB |
| `data/listening/irodori-vi.json` | Tên tiếng Việt của chủ đề, bài và hoạt động, soạn tay |
| `scripts/build-irodori-listening.py` | Dựng lại `irodori.json` từ PDF lời thoại (スクリプト) và mục lục của giáo trình |

```powershell
cd BackEnd; python scripts/build-irodori-listening.py <thư mục PDF> data/audio data/listening/irodori-vi.json data/listening/irodori.json
```

Âm thanh phục vụ tĩnh tại `/media/listening/`. Câu hỏi không lưu ở đâu: server sinh từ lời thoại
theo một hạt giống, gửi hạt giống cho app và sinh lại đúng bộ đó để chấm khi nộp.

### Thứ tự nét Kanji (luyện viết)

Hoạt ảnh thứ tự nét và màn luyện viết cần dữ liệu nét của từng chữ, lấy từ
[KanjiVG](https://kanjivg.tagaini.net) (© Ulrich Apel, giấy phép CC BY-SA 3.0):

```powershell
cd BackEnd
node scripts/import-kanji-strokes.js          # chỉ đọc: tải và in kế hoạch
node scripts/import-kanji-strokes.js --apply  # ghi vào Kanji.stroke_order_svg
```

Script tải bản KanjiVG đã ghim qua jsDelivr nên cần mạng; chữ đã có nét thì giữ
nguyên (thêm `--force` để nạp lại). Chữ chưa có nét thì app báo "chưa có dữ liệu
nét" thay vì vẽ sai.

### Video bài học

N5 bài 1–12, N4 bài 1–19 và N3 bài 1–9 đi theo các chủ đề cấp 1, 2 và 3 của *つながるひろがる
にほんごでのくらし* (Bộ Giáo dục Nhật Bản — MEXT); video ghi nguồn theo điều 6 trong quy ước sử dụng
của trang. Mỗi chủ đề có 3 cảnh và 1 video ôn tập (40 bài, 160 video). Lời thoại đã đối chiếu với
kịch bản chính thức của trang, bản dịch tiếng Việt đã soát. Video gốc để trong
`BackEnd/data/Video_baihoc/<N5|N4|N3>/<số bài>. <chủ đề>/`, đặt tên theo mẫu `10－1．Tên cảnh.mp4` và
`10. Ôn tập.mp4` (không commit vào git). Mỗi bài có một file mô tả `data/lesson-videos/<n5|n4|n3>-<số
bài>-<tên>.json` — tạo file này (chỉ cần `lesson.title`) trước khi stage bài mới.

```powershell
node scripts/stage-lesson-videos.js --level N4 --dry-run   # kiểm video gốc (bỏ --level là N5)
node scripts/stage-lesson-videos.js --level N4             # chép vào uploads/, cập nhật file mô tả
node scripts/import-lesson-videos.js --all                 # ghi vào database
```

Tên file gốc không phải lúc nào cũng đúng nội dung (N4 có nhiều bài bị xáo cảnh, file "Ôn tập"
chứa một cảnh hội thoại). Sau khi xem video, sắp lại `videos` trong file mô tả theo nội dung và đặt
`kind` (`scene` / `review`) — chạy stage lại vẫn giữ thứ tự, tên và `kind` đã sửa.

Thư mục nào có hai file giống hệt nhau từng byte, file đánh số bài khác thư mục, hoặc tên sai mẫu
thì bị từ chối nguyên thư mục và giữ nguyên hiện trạng. Video được dời mục lục lên đầu
(*faststart*) để khung hình đầu hiện ngay trên web, và thời lượng được lưu cùng video.

### Lời thoại chạy theo video

Bảng lời thoại tô sáng câu đang nói cần **mốc thời gian của từng câu**. Video không kèm track phụ
đề và trang nguồn cũng không có mốc thời gian, nên mốc được ghi trong lúc xem video.

**Cách nhanh nhất — công cụ trong app** (tài khoản quản trị): mở bài học → menu ⋮ → *Soạn lời
thoại video*. Chọn video, dán câu thoại (mỗi dòng `người nói | tiếng Nhật | roma-ji | tiếng Việt`),
bấm *Bắt đầu canh giờ*, phát video và nhấn **Space** đúng lúc từng câu bắt đầu (Backspace hoàn tác,
P phát/tạm dừng, ← lùi 3 giây). Xong bấm *Sao chép kết quả* và dán vào file `.txt` của bài, thay phần
dưới `## <tên file video>`.

**Nhập từ tài liệu Markdown** (mỗi video một bảng Nhật / roma-ji / Việt, như tài liệu lời thoại bài
2–12):

```powershell
node scripts/import-transcript-markdown.js [--level N4] --file <tài-liệu.md> [--file …] --dry-run
node scripts/import-transcript-markdown.js [--level N4] --file <tài-liệu.md> [--skip 11-S]
```

Mục của tài liệu ứng với file video theo số (`16-2` → `scene-2.mp4`, `16. Ôn tập` → `summary.mp4`).
`--skip` bỏ qua một mục không khớp video thật (`S` là video ôn tập).

File `.txt` đã có nội dung thì không bị đè, trừ khi thêm `--overwrite`.

File lời thoại `data/lesson-videos/<tên bài>.txt` là văn bản thuần, mỗi dòng một câu, năm ô ngăn
bằng `|`. Mỗi video trong app có ba phần học tương ứng: **Kịch bản** (mọi câu), **Mẫu câu** (câu có
`*` trước mốc, bấm là phát lại đúng đoạn đó) và **Từ vựng** (các dòng sau `### từ vựng`):

```text
## scene-1.mp4
00:05  | 客 / Kyaku / Khách | すみません。       | Sumimasen.           | Xin lỗi.
*00:07 | 客 / Kyaku / Khách | 駅はどこですか。   | Eki wa doko desu ka. | Nhà ga ở đâu ạ?
### từ vựng
駅 | えき | eki | nhà ga
```

`## <tên file video>` mở đầu một cảnh. Các ô lần lượt là: mốc `bắt đầu` hoặc `bắt đầu-kết thúc`
(thêm `*` ở đầu cho câu then chốt), người nói `tiếng Nhật / roma-ji / tiếng Việt` (hoặc chỉ
`tiếng Nhật / tiếng Việt`), câu tiếng Nhật, roma-ji, nghĩa tiếng Việt. Dòng từ vựng có bốn ô: mặt
chữ, cách đọc, roma-ji, nghĩa. Ô để trống nghĩa là không có — riêng câu tiếng Nhật, nghĩa tiếng Việt,
mặt chữ và nghĩa của từ là bắt buộc. Xem
`data/lesson-videos/n5-01-greeting.txt` để có mẫu đầy đủ của một bài 4 cảnh.

```powershell
node scripts/apply-transcript.js --all                  # bài chưa có .txt thì tạo khung đủ tiêu đề cảnh
node scripts/apply-transcript.js --lesson 9             # gõ xong, đọc n5-09-*.txt vào n5-09-*.json
node scripts/import-lesson-videos.js --all              # ghi vào database
```

Bài chưa có file `.txt` thì lệnh trên tạo sẵn khung với đúng tên từng cảnh, khỏi phải gõ tay
`## scene-1.mp4` (gõ sai tên là lời thoại không vào đâu cả). Sai định dạng được báo kèm số dòng và
giữ nguyên file mô tả. Tiêu đề cảnh chưa gõ câu nào thì bỏ qua, không xoá lời thoại đã có.
`import-lesson-videos.js` in ra cảnh nào còn thiếu, và `stage-lesson-videos.js` nhập lại video gốc
cũng không đụng tới lời thoại đã gõ.

### Chuyển dữ liệu streak cũ

Database có dữ liệu từ trước đợt đổi đường ghi XP (2026-09-20) cần chép lịch sử cũ sang nhật
ký mới một lần. Thứ tự bắt buộc — migration từ chối ghi nếu chưa có bản sao lưu đã khôi phục thử:

```powershell
node scripts/audit-user-streak.js                    # chỉ đọc: số liệu và múi giờ gợi ý
node scripts/backup-collections.js                   # ra backups/<thời điểm>/
node scripts/restore-collections.js --dir backups/<thời điểm> --target-db AppHocTiengNhat_restore_check
node scripts/migrate-streak-legacy.js --legacy-tz Asia/Ho_Chi_Minh              # chạy thử
node scripts/migrate-streak-legacy.js --legacy-tz Asia/Ho_Chi_Minh --apply --backup backups/<thời điểm>   --drop-legacy-arrays --remove-orphans
```

Chỉ truyền `--legacy-tz` khi audit xác định được múi giờ; không có cờ này migration bỏ qua
phần ngày cũ thay vì đoán. Chạy lại an toàn, không bao giờ sửa `total_xp`. Database
`AppHocTiengNhat` đã được chuyển ngày 2026-09-23.

`node scripts/smoke-learning-loop.js` chạy thử vòng ôn SRS → XP → chuỗi ngày trên một database
riêng `<DB_NAME>_smoke` cùng cluster: transaction, hai lượt ôn đồng thời, rollback. Database đó
tự xoá sau khi chạy.

`node scripts/clean-uploads.js` liệt kê ảnh đại diện và ảnh nhóm học cũ (tính năng đã gỡ) trong `uploads/` không còn bản
ghi nào dùng (ảnh cũ từ trước khi app biết xoá ảnh lúc thay); thêm `--apply` để xoá.

### 4. Chạy backend

```powershell
npm run dev      # nodemon, tự reload
npm start
```

API lắng nghe tại `http://localhost:3000`; endpoint `/` trả metadata và danh sách nhóm API.

### 5. Chạy ứng dụng

```powershell
cd ../FrontEnd
flutter pub get
flutter run
```

Client mặc định gọi `http://localhost:3000/api` trên web và `http://10.0.2.2:3000/api` trên
Android emulator. Chạy trên thiết bị thật thì truyền URL lúc build hoặc run thay vì sửa source:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api
flutter build web --dart-define=API_BASE_URL=https://api.example.com/api
```

## Tài khoản demo

`node scripts/seed-demo.js` tạo sẵn hai tài khoản kèm dữ liệu học mẫu: thẻ SRS đến hạn, lịch sử
học 20 ngày (chuỗi 13 ngày tới hôm qua — học một thẻ là lên 14 và mở huy hiệu), bài tập đã làm,
huy hiệu đã đạt, và bốn bạn học `demo_minhanh`, `demo_thulan`, `demo_quanghuy`, `demo_ducminh`
(mật khẩu `Demo123456`) để bảng xếp hạng có người:

| Vai trò | Tài khoản | Mật khẩu |
| --- | --- | --- |
| Học viên | `demo_hocvien` | `123456` |
| Quản trị | `demo_admin` | `DemoAdmin123!` |

Hai tài khoản này chỉ dành cho môi trường phát triển và demo local. Xoá chúng bằng
`node scripts/seed-demo.js --reset` trước khi đưa database lên môi trường công khai.

Nâng quyền admin cho một tài khoản tự đăng ký:

```powershell
node scripts/make-admin.js <TenDangNhap>
```

## Biến môi trường

Nguồn đầy đủ: `BackEnd/.env.example`.

### Bắt buộc

`validateEnvironment()` chạy lúc khởi động và dừng server trước khi mở cổng nếu giá trị sai:

| Biến | Ràng buộc |
| --- | --- |
| `MONGODB_URI` | Không được rỗng |
| `JWT_SECRET` | Tối thiểu 32 ký tự |
| `PORT` | Số nguyên 1–65535 |
| `BYPASS_AUTH` | Không được `true` khi `NODE_ENV=production` |
| `TRUST_PROXY` | Không được `true` (tin mọi proxy thì ai cũng giả được IP); dùng số proxy, vd `1` |

### Tuỳ chọn

| Nhóm | Biến |
| --- | --- |
| App | `DB_NAME` · `NODE_ENV` · `CORS_ORIGINS` · `TRUST_PROXY` (số reverse proxy đứng trước server, bỏ trống khi chạy thẳng) |
| Email khôi phục mật khẩu | `EMAIL_USER` · `EMAIL_PASSWORD` (Gmail app password) |
| Đăng nhập Google | `GOOGLE_CLIENT_ID` — bỏ trống thì tắt, xem [Đăng nhập bằng Google](#đăng-nhập-bằng-google) |
| Frontend | `FRONTEND_URL` — gốc của link trong email đặt lại mật khẩu |

Link khôi phục mật khẩu được dựng thành `<FRONTEND_URL>/#/reset-password?token=...`. Dấu `#`
là bắt buộc vì Flutter Web dùng hash routing. `FRONTEND_URL` phải trỏ tới nơi bản web thật sự
chạy, và `CORS_ORIGINS` phải chứa đúng origin đó.

Không commit `.env`. Nếu secret từng bị lộ thì xoay khoá chứ đừng chỉ xoá file — `JWT_SECRET`
bị lộ nghĩa là bất kỳ ai cũng tự ký được token admin.

## Kiểm thử

```powershell
cd BackEnd;  npm test                    # node --test, không cần MongoDB
cd FrontEnd; dart analyze --fatal-infos
cd FrontEnd; flutter test
```

Test backend dùng repository và service giả truyền qua tham số, nên không test nào đụng
MongoDB hay gọi API bên ngoài. Bộ test bao gồm smoke test Express, contract 153 route khoá
bằng sha256, contract model, chấm điểm JLPT và bài tập, lịch ôn SRS, luật streak và import
từ vựng.

Kiểm trên server thật và database thật (trước buổi demo, hoặc sau khi đổi hình dạng response):

```powershell
cd BackEnd; npm run dev                      # cửa sổ 1
cd BackEnd; node scripts/smoke-api.js        # cửa sổ 2: ~185 bước qua HTTP, tự dọn dữ liệu thử
cd BackEnd; node scripts/check-email.js      # Gmail có nhận EMAIL_USER / EMAIL_PASSWORD không (không gửi thư)
```

Quên mật khẩu luôn trả cùng một thông báo, kể cả khi gửi thư hỏng (báo lỗi thì lộ email nào có
tài khoản), nên thư không tới thì xem log backend hoặc chạy `check-email.js`.

CI chạy đúng bộ lệnh trên, cộng thêm `flutter build web --release` và integration test điều
hướng chạy trong Chrome headless ([ci.yml](.github/workflows/ci.yml)).

## Phát hành và triển khai

Bản phát hành phải biết địa chỉ API ngay lúc build, vì app không có ô nhập máy chủ. Thiếu
`--dart-define=API_BASE_URL` thì bản web gọi `localhost` và bản Android gọi `10.0.2.2`, tức là
chỉ chạy được trên máy phát triển:

```powershell
cd FrontEnd; flutter build web --release --dart-define=API_BASE_URL=https://<tên miền>/api
cd FrontEnd; flutter build apk --release --dart-define=API_BASE_URL=https://<tên miền>/api
```

### Ký bản phát hành Android

Chưa có `FrontEnd/android/key.properties` thì bản release được ký tạm bằng khoá debug: cài thử
được, nhưng không đưa lên Google Play được, và vì khoá debug mỗi máy một khác nên bản sau không
cài đè lên bản trước. Tạo khoá phát hành một lần:

```powershell
cd FrontEnd/android
New-Item -ItemType Directory -Force keys
keytool -genkey -v -keystore keys/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
Copy-Item key.properties.example key.properties   # ghi hai mật khẩu vừa đặt vào đây
```

`keytool` đi kèm JDK; chưa có trong PATH thì dùng bản trong Android Studio
(`C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`). `key.properties` và mọi tệp
`.jks` đã bị `.gitignore` chặn. Sao lưu tệp `.jks` cùng mật khẩu ra ngoài máy: mất khoá thì không
phát hành được bản cập nhật cho app đã lên cửa hàng.

### Triển khai lên máy chủ

`deploy/` chạy cả hệ thống trên một máy Linux có Docker: API trong container, Caddy làm reverse
proxy có HTTPS tự động (Let's Encrypt), và cả hai dùng chung một tên miền — bản web ở `/`, API ở
`/api`, media ở `/uploads` và `/media`. Cùng một origin nên bản web không vướng CORS. MongoDB
dùng Atlas như lúc phát triển; muốn chạy MongoDB trên cùng máy thì thêm `--profile local-db`
và đặt `MONGODB_URI=mongodb://mongo:27017`.

1. Trỏ bản ghi A của tên miền về IP máy chủ, mở cổng 80 và 443.
2. Trên máy chủ: clone repo, tạo `BackEnd/.env` như mục [Cấu hình `.env`](#2-cấu-hình-env).
   `NODE_ENV`, `PORT`, `TRUST_PROXY`, `FRONTEND_URL` và `CORS_ORIGINS` do
   `deploy/docker-compose.yml` đặt theo tên miền, không cần ghi.
3. Chép media từ máy phát triển. Khoảng 3,2 GB không nằm trong git và không nằm trong ảnh
   Docker, mà được gắn vào container:

   ```powershell
   scp -r BackEnd/uploads <user>@<máy chủ>:<thư mục repo>/BackEnd/       # ảnh, video bài học (~2,6 GB)
   scp -r BackEnd/data/audio <user>@<máy chủ>:<thư mục repo>/BackEnd/data/  # bài nghe いろどり (~640 MB)
   ```

   Container chạy bằng user `node` (uid 1000), nên trên máy chủ chạy
   `sudo chown -R 1000:1000 BackEnd/uploads` để admin tải ảnh và video lên được.
4. Build bản web trên máy phát triển với `API_BASE_URL=https://<tên miền>/api` (lệnh ở đầu mục),
   rồi chép `FrontEnd/build/web` sang `<thư mục repo>/FrontEnd/build/web` trên máy chủ.
5. Khởi động:

   ```bash
   cd deploy
   cp .env.example .env        # ghi DOMAIN
   docker compose up -d --build
   docker compose logs -f api  # chờ dòng "Server đang chạy", xem có cảnh báo gửi thư không
   ```

Cập nhật mã: `git pull` rồi `docker compose up -d --build`; media và chứng chỉ HTTPS nằm ngoài
container nên giữ nguyên. Chạy script trong container, vd nâng quyền admin:
`docker compose exec api node scripts/make-admin.js <TenDangNhap>`. Trang chính sách riêng tư
tĩnh nằm ở `https://<tên miền>/privacy.html`, là địa chỉ cần khai khi đưa app lên Google Play.

Media phục vụ thẳng từ ổ đĩa máy chủ qua Express. Đủ cho buổi demo và một nhóm người học nhỏ;
nhiều người xem video cùng lúc thì nên chuyển `uploads/lesson-videos` sang kho lưu trữ đối tượng
có CDN, việc này cần sửa cách lưu đường dẫn video.

**Giới hạn tần suất chỉ đúng khi chạy một instance.** Bộ đếm của `createRateLimiter`
(`BackEnd/src/middleware/security.middleware.js`) nằm trong RAM của tiến trình: khởi động lại
container là bộ đếm về 0, và nếu chạy nhiều bản API sau load balancer thì mỗi bản đếm riêng, nên
giới hạn thực tế nhân lên theo số bản. `deploy/` chạy đúng một container nên giới hạn vẫn đúng.
Muốn mở rộng ra nhiều instance thì chuyển bộ đếm sang một store dùng chung (Redis, hoặc một
collection MongoDB có TTL index) trước đã.

**Cảnh báo `npm audit` còn lại.** `npm audit --omit=dev` báo 8 lỗ hổng (2 high, 6 moderate),
tất cả nằm trong chuỗi phụ thuộc của `exceljs` 4.x (`unzipper`, `archiver`, `glob`, `uuid`).
"Bản sửa" mà npm gợi ý là hạ xuống `exceljs@1.7.0`, cũ hơn và đổi API, nên không áp. Mức rủi ro
thực tế thấp: app chỉ dùng `workbook.xlsx.load(buffer)` để đọc file Excel admin tải lên, đọc trong
bộ nhớ, không giải nén ra ổ đĩa (lỗi Zip Slip của `unzipper` cần bước đó) và không ghi file
Excel; route nhập Excel chỉ admin gọi được. Khi `exceljs` ra bản vá chuỗi phụ thuộc thì nâng
lên và chạy lại `npm test`.

### Triển khai miễn phí (Render + Hugging Face)

`render.yaml` dựng web và API trong một container trên Render Free; MongoDB vẫn ở Atlas. Render
Free không có ổ đĩa lâu dài, nên video và âm thanh nằm ở một kho dataset Hugging Face **riêng tư**:
server giữ token, xin link ký sẵn có hạn rồi chuyển hướng trình phát tới đó
(`BackEnd/src/shared/files/media-mirror.js`).

1. Đăng nhập Hugging Face trên máy (`hf auth login`), rồi đẩy media lên:

   ```powershell
   hf repos create mixi-media --type dataset --private
   hf upload <tài khoản>/mixi-media BackEnd/uploads/lesson-videos uploads/lesson-videos --type dataset
   hf upload <tài khoản>/mixi-media BackEnd/uploads/news uploads/news --type dataset
   hf upload <tài khoản>/mixi-media BackEnd/uploads/DeThi uploads/DeThi --type dataset
   hf upload <tài khoản>/mixi-media BackEnd/data/audio audio --type dataset
   ```

2. Atlas → Network Access: cho phép `0.0.0.0/0`, vì Render Free không có IP cố định riêng.
3. Render → New → Blueprint → chọn repo. Điền `MONGODB_URI`, `HF_MEDIA_REPO`
   (`<tài khoản>/mixi-media`) và `HF_TOKEN` (token **chỉ đọc**, giới hạn đúng kho đó).
4. Build APK với `API_BASE_URL=https://<tên>.onrender.com/api`, đẩy lên kho ở `download/mixi.apk`;
   link tải là `https://<tên>.onrender.com/download/mixi.apk`.

Giới hạn của gói miễn phí: ngủ sau 15 phút không ai dùng và mất khoảng một phút để thức, chặn cổng
SMTP nên "Quên mật khẩu" không gửi được thư, ảnh người dùng tải lên mất khi container khởi động lại.

### Đăng nhập bằng Google

Server và app dùng chung một OAuth client ID loại **Web**. Đó là mã công khai, không cần client
secret. Thiếu mã thì app ẩn nút Google, mọi thứ khác chạy như thường.

1. [Google Cloud Console](https://console.cloud.google.com/) → tạo project → Google Auth Platform:
   Audience là **External**, rồi **Publish app** (để ở Testing thì chỉ email trong danh sách thử vào được).
   Chỉ dùng quyền mặc định (họ tên, email) nên Google không cần duyệt ứng dụng.
2. Clients → Create client → **Web application**. Authorized JavaScript origins: địa chỉ bản web, thêm
   `http://localhost` và `http://localhost:<cổng>` để thử trên máy.
3. Clients → Create client → **Android**: package `com.apphoctiengnhat.app` và SHA-1 của khoá ký APK
   (`apksigner verify --print-certs app-release.apk`). Không dùng mã của client này ở đâu cả; thiếu nó thì
   bản Android chọn tài khoản xong không vào được. Đổi khoá ký thì thêm SHA-1 mới.
4. Ghi client ID **Web** vào `GOOGLE_CLIENT_ID` của server, và build app kèm
   `--dart-define=GOOGLE_CLIENT_ID=<mã>`. Trên Render, `render.yaml` giữ giá trị này cho cả hai.

Email Google trùng tài khoản cũ thì app hỏi mật khẩu cũ một lần rồi mới nối, vì đăng ký không xác minh
email. Google chặn đăng nhập trong trình duyệt nhúng của Zalo, Messenger: app nhắc mở bằng Chrome hoặc Safari.

### Gửi thư quên mật khẩu

"Quên mật khẩu" gửi thư qua Gmail bằng **mật khẩu ứng dụng**, không phải mật khẩu đăng nhập
Gmail. Google trả lỗi `535` khi mật khẩu ứng dụng sai hoặc đã bị thu hồi. Cách tạo mật khẩu mới:

1. Bật xác minh 2 bước cho tài khoản Gmail gửi thư.
2. Vào <https://myaccount.google.com/apppasswords>, tạo một mật khẩu ứng dụng, chép 16 ký tự.
3. Ghi vào `EMAIL_PASSWORD` trong `BackEnd/.env` (bỏ dấu cách), `EMAIL_USER` là địa chỉ Gmail đó.
4. `node scripts/check-email.js` để kiểm tra mà không gửi thư.

Server cũng tự kiểm lúc khởi động và in cảnh báo nếu Gmail từ chối, nên không cần đợi tới lúc có
người quên mật khẩu mới biết.

## Nguồn nội dung và giấy phép

App dùng nội dung của nhiều nguồn với điều kiện khác nhau. Vì vậy **app phải giữ miễn phí, không
quảng cáo**, và ghi nguồn như dưới đây. Màn **Về ứng dụng** trong Cài đặt hiện đúng danh sách này
cho người dùng (`FrontEnd/lib/features/settings/models/app_credits.dart`); thêm nguồn thì ghi cả
hai chỗ.

| Nội dung | Nguồn | Điều kiện |
| --- | --- | --- |
| Video và lời thoại 40 bài học tình huống | つながるひろがる にほんごでのくらし (文部科学省) | Ghi nguồn theo quy ước sử dụng của trang |
| Âm thanh và lời thoại bài nghe | 『いろどり 生活の日本語』 (© The Japan Foundation) | Giáo dục phi thương mại, phải ghi nguồn; app còn ghi nguồn ở danh sách bài nghe và màn kết quả |
| Từ vựng N5–N4 | *Minna no Nihongo* I, II | Có bản quyền. Dùng được cho đồ án học tập miễn phí; phát hành rộng thì phải xin phép |
| Từ vựng N3–N1 | *Mimikara Oboeru Goi Training* N3, N2, N1 | Có bản quyền, như trên |
| Âm đọc, nghĩa tiếng Anh, số nét, bộ thủ của kanji | KANJIDIC2 (EDRDG) | Giấy phép EDRDG (CC BY-SA), ghi nguồn |
| Thứ tự nét kanji và kana | KanjiVG (© Ulrich Apel) | CC BY-SA 3.0 |
| Cấp JLPT của kanji | Danh sách của Jonathan Waller (tanos.co.uk) | Ghi nguồn |
| Một phần câu ví dụ | Tatoeba | CC BY 2.0 FR |
| Bài đọc ở mục Tin tức và ảnh minh hoạ | Do AI soạn và tạo | Mỗi bài ghi rõ "Bài luyện đọc do AI soạn", không phải tin thời sự |
| Đề JLPT N5 7/2024 và file nghe N5 7/2017 | Đề thi của The Japan Foundation và JEES, lấy từ bản chia sẻ trên mạng | Có bản quyền. Chỉ dùng tạm để thử trong đồ án; gỡ trước khi phát hành |
| Ngữ pháp, đề luyện JLPT soạn riêng, nghĩa tiếng Việt và âm Hán Việt của kanji | Soạn riêng cho app | — |
| Phông Nunito Sans và Noto Sans JP | Google Fonts, đóng gói trong `FrontEnd/assets/google_fonts/` | SIL OFL 1.1; văn bản giấy phép đi kèm và hiện trong màn giấy phép của app. Noto Sans JP là bản cắt gọn (`FrontEnd/tool/subset_noto_sans_jp.py`), giữ JIS X 0208 và mọi chữ có trong kho nội dung |

Muốn phát hành rộng (đưa lên cửa hàng cho mọi người, thu phí, đặt quảng cáo) thì có hai đường:
xin phép nhà xuất bản của hai giáo trình từ vựng, hoặc thay kho từ vựng bằng
[JMdict](https://www.edrdg.org/wiki/index.php/JMdict-EDICT_Dictionary_Project) (EDRDG, CC BY-SA)
cộng nghĩa tiếng Việt tự soạn. Bài nghe いろどり thì không dùng thương mại được trong mọi trường hợp.

## Thuật ngữ trong giao diện

Một thứ chỉ mang một tên ở mọi màn. Bảng này được kiểm bằng `FrontEnd/test/copy_guard_test.dart`:
test đọc mọi chuỗi chữ trong `lib/` và chặn tên cũ quay lại, kèm chặn emoji (icon đi qua `LineIcon`
hoặc `Icons.*`).

| Khái niệm | Dùng | Không dùng |
| --- | --- | --- |
| Số ngày học liên tiếp | Chuỗi ngày | Streak, Chuỗi học |
| Bậc XP của tài khoản | Cấp | Level |
| Bậc của một nhóm huy hiệu | Bậc | Cấp |
| N5–N1 | Trình độ | Cấp độ, Level |
| Mốc tích luỹ "đạt 200 từ" | Cột mốc | Mục tiêu học tập |
| XP cần mỗi ngày | Mục tiêu ngày | — |
| Màn thông tin tài khoản | Hồ sơ | Thông tin cá nhân |
| Gửi lỗi và ý tưởng | Báo lỗi và góp ý | Báo cáo & góp ý |
| Danh sách bài theo thứ tự | Lộ trình (chỉ một chỗ) | Lộ trình bài học |
| Bản tải về máy | Bản đã tải | cache |
| Thẻ tự tạo | Bộ thẻ | Flashcard (khi nói về bộ) |

Chính tả: dấu đặt kiểu mới (Xoá, Huỷ, Tuỳ, khoá); dấu `·` ngăn các mẩu trên một dòng, dấu `•` chỉ
đứng đầu dòng liệt kê. Giao diện chỉ có tiếng Việt.

## Cấu trúc thư mục

```text
BackEnd/
├── src/
│   ├── app.js              Express composition, middleware, đăng ký route
│   ├── server.js           validate env · kết nối DB · listen · shutdown
│   ├── config/             env.js · database.js
│   ├── middleware/         auth · upload · security (rate limit) · error
│   ├── modules/            24 domain: vocabulary · srs · lessons · kanji
│   │                       grammar · exercise · jlpt · users · streaks…
│   └── shared/http/        api-error · async-handler · respond · validate
├── model/                  26 Mongoose model
├── scripts/                seed-* · import-* · make-admin
└── tests/                  test đơn vị, không cần DB

FrontEnd/
├── lib/
│   ├── app/                App widget · router · theme token · i18n
│   ├── core/               ApiClient · offline cache · ViewState · responsive
│   ├── features/           28 feature tự chứa: screens/ widgets/ providers/
│   │                       services/ models/
│   └── shared/             widget dùng chung nhiều feature
├── test/                   widget và unit test
└── integration_test/       luồng điều hướng trên trình duyệt

deploy/                     docker-compose.yml · Caddyfile (HTTPS) · .env.example
```
