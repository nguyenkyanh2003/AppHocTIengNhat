/**
 * Kho ngữ pháp N5–N3 và việc gắn ngữ pháp vào bài học — phần thuần của
 * `import-grammar-catalog.js`.
 *
 * Bài học tình huống dạy qua video có lời thoại, nên ngữ pháp của một bài là
 * những mẫu **thật sự xuất hiện** trong lời thoại đó: mỗi mẫu có một dấu hiệu
 * nhận biết (biểu thức chính quy trên câu tiếng Nhật). Mẫu không có dấu hiệu
 * đủ chắc (は, が, に...) thì không tự gắn — thà thiếu còn hơn gắn bừa.
 */

export const LEVELS = ['N5', 'N4', 'N3', 'N2', 'N1'];
export const grammarKey = (grammar) => `${grammar.level}:${grammar.title}`;

/**
 * Tám mẫu đầu tiên của kho được đặt tên trước khi có quy ước "〜mẫu ở thể lịch
 * sự": tên lẫn chữ Latin ("てform + いる"), và năm mẫu xếp N4 dù giáo trình sơ
 * cấp dạy ở nửa đầu (Minna no Nihongo bài 13–18, tức N5).
 *
 * Sửa trên chính bản ghi cũ chứ không tạo bản mới: bài học trỏ tới ngữ pháp
 * bằng `_id`.
 */
const RENAMES = [
  { from: 'N4:てform + ください', to: { title: '〜てください', level: 'N5' } },
  { from: 'N4:てform + いる', to: { title: '〜ています', level: 'N5', structure: 'Động từ thể て + います' } },
  { from: 'N4:たい', to: { title: '〜たいです', level: 'N5', structure: 'Động từ (bỏ ます) + たいです' } },
  { from: 'N4:ないでください', to: { title: '〜ないでください', level: 'N5' } },
  { from: 'N4:ことができる', to: { title: '〜ことができます', level: 'N5', structure: 'Động từ thể từ điển + ことができます' } },
  { from: 'N3:ようにする', to: { title: '〜ようにする', level: 'N3' } },
  { from: 'N3:ようになる', to: { title: '〜ようになる', level: 'N3' } },
  { from: 'N3:という', to: { title: '〜という', level: 'N3' } },
];

/** Bản ghi còn mang tên cũ. Tên mới đã có bản ghi khác thì bỏ qua, không tạo hai mẫu trùng tên. */
export const planGrammarRenames = (grammars) => {
  const byKey = new Map(grammars.map((grammar) => [grammarKey(grammar), grammar]));
  return RENAMES.filter(({ from, to }) => byKey.has(from) && !byKey.has(grammarKey(to))).map(({ from, to }) => ({
    id: byKey.get(from)._id,
    from,
    to,
  }));
};

/** Số mẫu tối đa gắn vào một bài — đủ để học, không thành danh sách dài. */
export const MAX_GRAMMAR_PER_LESSON = 6;

const MARKERS = {
  'N5:です / だ': 'です',
  'N5:を (wo)': 'を',
  'N5:ます / ません': 'ません(?!か|でした)',
  'N5:ました / ませんでした': 'ました|ませんでした',
  'N5:〜てください': '[てで]ください',
  'N5:〜ています': '[てで]います|[てで]いる',
  'N5:〜ないでください': 'ないでください',
  'N5:〜たいです': 'たい(です|んです|と思)',
  'N5:〜ことができます': 'ことができ',
  'N3:〜ようにする': 'ようにし',
  'N3:〜という': 'という',
  'N3:〜ようになる': 'ようにな',
  // Dạng nói: chỉ nhận って đứng sau câu/danh từ — って của thể て (行って, 持って) không tính.
  'N3:〜って (trích dẫn, nêu chủ đề – văn nói)': 'んだって|のって|っていう|って(言|書|思)',
  'N3:〜ということだ / 〜ってこと (tóm lại, xác nhận)': 'ってこと|っていうこと|ということ',
  'N3:〜たびに': 'たびに',
  'N3:〜によって / 〜による (tùy theo)': 'によって|による',
  'N3:〜うちに': 'のうちに|ないうちに|[るいた]うちに',
  'N3:〜なきゃ / 〜なくちゃ / 〜ないといけない': 'なきゃ|なくちゃ|ないといけ',
  'N3:〜とく (dạng nói của 〜ておく)': '[いっえけせてねへめれげべ]と(く[。ねよ]|い[たて])|んど(く[。ねよ]|い[たて])',
  'N3:〜ほど〜ない': 'ほど.{0,8}ない',
  // 落として (làm rơi) và 〜ようとして (định làm) không phải "với tư cách".
  'N3:〜として': '(?<![落おう])として',
  'N3:〜ばよかった': 'ばよかった',
  'N3:〜といい / 〜といいですね (mong muốn, khuyên)': '[るうくすつむぶぐ]といい',
  'N3:〜たらどう (gợi ý)': '[たど]ら[？?]|[たど]らどう',
  'N3:〜気がする': '気がし|気がす',
  'N3:〜んじゃない (nêu ý kiến nhẹ nhàng)': 'んじゃない|んじゃありません',
  // 見せていただく là động từ 見せる (cho xem), không phải thể sai khiến.
  'N3:〜させていただく': '(?<!見)せていただ',
  'N3:〜とか〜とか': 'とか.{0,25}とか',
  'N3:〜くらい / 〜ぐらい (mức độ)': 'ない[ぐく]らい',

  'N5:の (sở hữu)': '[一-龯ァ-ヶ]の[一-龯ァ-ヶ]',
  'N5:や〜など': 'など',
  'N5:へ (hướng đi)': '[一-龯ァ-ヶー]へ',
  'N5:から〜まで': 'から.{1,15}まで',
  'N5:か (câu hỏi)': 'ですか|ますか',
  'N5:ね / よ': '(です|ます)[ねよ]',
  'N5:これ / それ / あれ': '(これ|それ|あれ)(は|が|を)',
  'N5:この / その / あの': '(この|その|あの)[一-龯ァ-ヶ]',
  'N5:ここ / そこ / あそこ': '(ここ|そこ|あそこ)(は|に|で|が)',
  'N5:Tính từ đuôi い': '[一-龯]い(です|(?!方)[一-龯])',
  'N5:Quá khứ của tính từ và danh từ': 'かったです|でした',
  'N5:あります / います': 'あります|います',
  'N5:N1 は N2 に あります / います': 'に(あります|います)',
  'N5:〜ませんか': 'ませんか',
  'N5:〜ましょう / 〜ましょうか': 'ましょう',
  'N5:〜が好きです / 上手です / わかります': 'が(好き|上手|下手|わかり|嫌い)',
  'N5:〜から (lý do)': '(です|ます|い|た)から[、。]',
  'N5:〜て、〜 (nối hành động)': '[てで]、',
  'N5:〜てから': '[てで]から',
  'N5:〜てもいいです': '[てで]もいい',
  'N5:〜てはいけません': '[てで]はいけ',
  'N5:〜なければなりません': 'なければ',
  'N5:〜なくてもいいです': 'なくてもいい',
  'N5:〜たことがあります': '[たど]ことがあ',
  'N5:〜たり〜たりします': '[たど]り.{1,12}[たど]り',
  'N5:〜ほうがいいです': 'ほうがいい',
  'N5:〜より〜のほうが': 'より|のほうが',
  'N5:〜の中で〜がいちばん': 'いちばん|一番',
  'N5:Vます + に行きます (mục đích)': '(い|き|し|ち|べ|み|り|び|ぎ|見|寝)に(行|来|帰)',
  'N5:〜がほしいです': 'がほしい|が欲しい',
  'N5:もう〜ました / まだ〜ていません': 'もう.{1,10}ました|まだ.{1,10}ていません',
  'N5:〜前に': '(?<!名)前に',
  'N5:〜た後で': '[たど]後で|の後で|[たど]あとで',
  'N5:〜くなります / 〜になります': 'くなり|になり',
  'N5:〜とき': 'とき|時、',
  'N5:〜でしょう': 'でしょう',
  'N5:〜と思います': 'と思',
  'N5:〜と言いました': 'と言',
  'N5:Số đếm + Trợ số từ': '[一二三四五六七八九十0-9０-９]+(つ|人|枚|台|回|本|個|杯)',

  'N4:〜と (điều kiện tất yếu)': '(る|ない|う|く|す|つ|む|ぶ|ぐ)と、',
  'N4:〜たら': '[たど]ら',
  'N4:〜ば': 'ければ|えば|れば|けば|せば|てば|めば|べば|げば',
  'N4:〜なら': 'なら',
  'N4:〜ても': '[てで]も、',
  'N4:〜ので': 'ので',
  'N4:〜のに': 'のに',
  'N4:〜ために': 'ために',
  'N4:〜ように (mục đích)': 'ように',
  'N4:〜てしまいます': '[てで]しま|ちゃ[いっう]|じゃ[いっう]',
  'N4:〜ておきます': '[てで]お[きいく]',
  'N4:〜てあります': '[てで]あり',
  'N4:〜てみます': '[てで]み(ます|たい|る|ました|て)',
  'N4:〜てあげます / 〜てくれます / 〜てもらいます': '[てで](あげ|くれ|もら)',
  'N4:〜やすい / 〜にくい': 'やすい|にくい',
  'N4:〜すぎます': 'すぎ|過ぎ',
  'N4:〜そうです (trông có vẻ)': '[^う]そうです|そうな|そうに',
  'N4:〜そうです (nghe nói)': '(る|た|い|だ)そうです',
  'N4:〜ようです': 'ようです|みたい',
  'N4:〜らしい': 'らしい',
  'N4:〜かもしれません': 'かもしれ',
  'N4:〜はずです': 'はず',
  'N4:〜つもりです': 'つもり',
  'N4:Thể ý chí 〜（よ）うと思っています': '(おう|よう|こう|そう|とう|もう|ろう)と思',
  'N4:Thể khả năng (〜られる)': '(行け|読め|書け|話せ|飲め|見られ|食べられ|来られ|でき)(ます|る|ない|ません)',
  'N4:Thể bị động (〜られる)': 'られ(ました|ます|る)',
  'N4:Thể sai khiến (〜させる)': 'させ|かせ[てまる]|らせ[てまる]|わせ[てまる]',
  'N4:Tôn kính ngữ (尊敬語)': 'いらっしゃ|召し上が|おっしゃ|ご覧|お.{1,4}になり',
  'N4:Khiêm nhường ngữ (謙譲語)': '申し|参り|いただ|伺|お.{1,4}します|拝見',
  'N4:〜ながら': 'ながら',
  'N4:〜し、〜し': 'し、',
  'N4:〜かどうか / 疑問詞 + か': 'かどうか',
  'N4:〜始めます / 〜終わります / 〜続けます': '始め|終わり|続け',
  'N4:〜方 (cách làm)': '[^一-龯]方(を|が|は)|かた(を|が|は)',
  'N4:〜ことにします / 〜ことになります': 'ことにし|ことにな',
  'N4:〜ところです': 'ところです|ところだ',
  'N4:〜たばかりです': '[たど]ばかり',
  'N4:〜までに': 'までに',
  'N4:Thể mệnh lệnh và cấm chỉ': 'るな[。！]',
  'N4:〜ていただけませんか': '[てで]いただけ|[てで]くださいません',
  'N4:〜んです': 'んです',
  'N4:〜ば〜ほど': 'ほど',
  'N4:〜ように言います / 〜ようにしてください': 'ように(言|して)',
  'N4:〜てほしい': '[てで]ほしい|[てで]欲しい',
};

/** Biểu thức nhận biết mẫu ngữ pháp; `null` khi mẫu không tự gắn. */
export const markerOf = (grammar) => {
  const source = MARKERS[grammarKey(grammar)];
  return source ? new RegExp(source) : null;
};

const NARRATOR = 'ナレーター';

/**
 * Câu **hội thoại** của bài: lời các nhân vật trong video tình huống và phần
 * hội thoại. Bỏ video ôn tập và lời người dẫn — đó là câu giảng giải về ngữ
 * pháp, dò mẫu trên đó sẽ gắn nhầm mẫu mà bài không dạy.
 */
export const lessonSentences = (lesson) => [
  ...(lesson.videos ?? [])
    .filter((video) => video.kind !== 'review')
    .flatMap((video) => (video.transcript ?? []).filter((line) => line.speaker_ja && line.speaker_ja !== NARRATOR))
    .map((line) => line.text_ja),
  ...(lesson.dialogue ?? []).map((turn) => turn.text_ja),
].filter(Boolean);

/**
 * Ngữ pháp cho từng bài chưa gắn ngữ pháp: các mẫu xuất hiện trong lời thoại,
 * không khó hơn cấp của bài. Mẫu đúng cấp của bài xếp trước (bài N3 dạy ngữ
 * pháp N3 trước khi nhắc lại N4), rồi tới mẫu "hiếm" (ít bài có) vì đó là
 * điểm riêng của bài; tối đa [MAX_GRAMMAR_PER_LESSON] mẫu.
 *
 * `relinkLevels`: bài thuộc các cấp này được xếp lại dù đã có ngữ pháp — dùng
 * khi kho vừa có thêm mẫu của đúng cấp đó (vd bài N3 trước đây chỉ gắn được
 * mẫu N5–N4).
 *
 * Kèm `lesson_id` cho mẫu chưa có bài: bài đầu tiên (theo cấp rồi thứ tự) dùng
 * mẫu đó.
 *
 * @returns `{ lessons: [{ id, title, grammarIds, relinked }], grammarLessons: [{ id, lessonId }] }`
 */
export const planLessonGrammar = ({ lessons, grammars, relinkLevels = [] }) => {
  const rank = (level) => LEVELS.indexOf(level);
  const detectable = grammars.map((grammar) => ({ grammar, marker: markerOf(grammar) })).filter((item) => item.marker);
  const ordered = [...lessons].sort((a, b) => rank(a.level) - rank(b.level) || (a.order ?? 0) - (b.order ?? 0));

  const found = new Map();
  for (const lesson of ordered) {
    const text = lessonSentences(lesson).join('\n');
    found.set(
      lesson,
      detectable.filter(({ grammar, marker }) => rank(grammar.level) <= rank(lesson.level) && marker.test(text)),
    );
  }

  const lessonCount = new Map();
  for (const matches of found.values()) {
    for (const { grammar } of matches) lessonCount.set(String(grammar._id), (lessonCount.get(String(grammar._id)) ?? 0) + 1);
  }

  const lessonPlans = [];
  const firstLesson = new Map();
  for (const lesson of ordered) {
    const matches = found.get(lesson);
    for (const { grammar } of matches) {
      if (!firstLesson.has(String(grammar._id))) firstLesson.set(String(grammar._id), lesson._id);
    }
    const relinked = relinkLevels.includes(lesson.level);
    if (((lesson.grammars ?? []).length > 0 && !relinked) || matches.length === 0) continue;
    const ownLevel = ({ grammar }) => (grammar.level === lesson.level ? 0 : 1);
    const picked = [...matches]
      .sort(
        (a, b) =>
          ownLevel(a) - ownLevel(b) ||
          lessonCount.get(String(a.grammar._id)) - lessonCount.get(String(b.grammar._id)) ||
          rank(b.grammar.level) - rank(a.grammar.level),
      )
      .slice(0, MAX_GRAMMAR_PER_LESSON)
      .map(({ grammar }) => grammar._id);
    lessonPlans.push({ id: lesson._id, title: lesson.title, grammarIds: picked, relinked });
  }

  const grammarLessons = grammars
    .filter((grammar) => !grammar.lesson_id && firstLesson.has(String(grammar._id)))
    .map((grammar) => ({ id: grammar._id, lessonId: firstLesson.get(String(grammar._id)) }));

  return { lessons: lessonPlans, grammarLessons };
};
