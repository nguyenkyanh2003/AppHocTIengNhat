/**
 * Kho luyện nghe viết tay, đúng khuôn `data/listening/irodori.json`, cho các
 * test của module listening: đủ hội thoại có tên người, con số, từ katakana
 * và một thông báo để mọi dạng câu hỏi đều dựng được.
 */
const line = (speaker, ruby) => ({ speaker, text: ruby.replace(/\{([^|{}]*)\|[^{}]*\}/g, '$1'), ruby });

const track = (id, lines) => ({ id, file: `X_[${id}]_kiku.mp3`, lines });

export const LISTENING_FIXTURE = {
  books: [
    { key: 'X', code: 'starter', name_ja: '入門', name_vi: 'Nhập môn', cefr: 'A1' },
    { key: 'Z', code: 'elementary2', name_ja: '初級2', name_vi: 'Sơ cấp 2', cefr: 'A2' },
  ],
  lessons: [
    {
      book: 'starter', lesson: 3, topic: 2, topic_ja: '私のこと', topic_vi: 'Về bản thân', topic_mark: '私',
      title_ja: 'よろしくお願いします', title_vi: 'Rất mong được giúp đỡ',
      activities: [{
        no: 1, title_ja: 'はじめまして', title_vi: 'Tự giới thiệu lần đầu gặp',
        tracks: [track('03-01', [
          line('A', 'はじめまして。リンです。ベトナムから{来|き}ました。'),
          line('B', 'リンさん、どうぞよろしく。'),
          line('A', 'よろしくお{願|ねが}いします。'),
        ])],
      }],
    },
    {
      book: 'starter', lesson: 5, topic: 3, topic_ja: '好きな食べ物', topic_vi: 'Món ăn yêu thích', topic_mark: '食',
      title_ja: 'うどんが好きです', title_vi: 'Tôi thích udon',
      activities: [
        {
          no: 1, title_ja: '魚、好きですか？', title_vi: 'Bạn có thích cá không?',
          tracks: [
            track('05-01', [
              line('佐々木', 'カムラーさん、{魚|さかな}、{好|す}きですか？'),
              line('カムラー', 'はい、{好|す}きです。'),
              line('佐々木', '{肉|にく}は？'),
              line('カムラー', '{肉|にく}も{好|す}きです。'),
            ]),
            track('05-02', [
              line('佐々木', 'マリさんは、{魚|さかな}、{好|す}きですか？'),
              line('マリ', 'はい、とても{好|す}きです。'),
              line('佐々木', '{野菜|やさい}は？'),
              line('マリ', '{野菜|やさい}は{好|す}きじゃないです。'),
            ]),
          ],
        },
        {
          no: 3, title_ja: 'お茶、飲みますか？', title_vi: 'Mời uống trà',
          tracks: [track('05-20', [
            line('A', 'セシルさん、お{茶|ちゃ}、{飲|の}みますか？'),
            line('B', 'あ、はい、お{願|ねが}いします。'),
            line('A', 'コーヒーもありますよ。'),
            line('B', 'じゃあ、コーヒーをください。'),
          ])],
        },
      ],
    },
    {
      book: 'starter', lesson: 13, topic: 7, topic_ja: '街を歩く', topic_vi: 'Dạo phố', topic_mark: '街',
      title_ja: 'このバスは空港に行きますか？', title_vi: 'Xe buýt này có đi sân bay không?',
      activities: [{
        no: 1, title_ja: '何番線ですか？', title_vi: 'Tàu đi ở sân ga số mấy?',
        tracks: [track('13-03', [
          line('A', 'すみません。このバスは、{空港|くうこう}に{行|い}きますか？'),
          line('B', 'いいえ、{空港|くうこう}は23{番|ばん}のバスです。'),
          line('A', '23{番|ばん}ですね。わかりました。'),
        ])],
      }],
    },
    {
      book: 'starter', lesson: 16, topic: 8, topic_ja: '店で', topic_vi: 'Ở cửa hàng', topic_mark: '店',
      title_ja: 'これ、いくらですか？', title_vi: 'Cái này bao nhiêu tiền?',
      activities: [{
        no: 1, title_ja: '1,980円です', title_vi: 'Giá 1.980 yên',
        tracks: [
          track('16-07', [
            line('客', 'あのう、これ、いくらですか？'),
            line('店員', '300{円|えん}です。'),
            line('客', 'じゃあ、これ、ください。'),
          ]),
          track('16-08', [
            line('客', 'すみません。このカレンダー、いくらですか？'),
            line('店員', 'これ？　1,980{円|えん}。'),
            line('客', 'ありがとうございます。'),
          ]),
        ],
      }],
    },
    {
      book: 'elementary2', lesson: 16, topic: 8, topic_ja: '自然と環境', topic_vi: 'Thiên nhiên và môi trường', topic_mark: '然',
      title_ja: '地震が来ても、あわてて動かないでください', title_vi: 'Động đất thì đừng vội chạy',
      activities: [{
        no: 1, title_ja: '緊急地震速報です', title_vi: 'Cảnh báo động đất khẩn cấp',
        tracks: [{
          id: '16-02',
          file: 'Z_[16-02]_kiku1.mp3',
          lines: [
            line(null, 'お{客様|きゃくさま}にお{知|し}らせいたします。ただいま、2{階|かい}で{火災|かさい}が{発生|はっせい}しました。'),
            line(null, '{西側|にしがわ}の{出口|でぐち}から{避難|ひなん}してください。'),
          ],
        }],
      }],
    },
  ],
};
