/**
 * File nghe của một đề JLPT — phần thuần của các script nhập đề có phần Nghe.
 *
 * Trong file dữ liệu, `group_audio` (file chung của cả phần, dùng khi thi) và
 * `audio` (đoạn riêng của từng câu, dùng khi luyện nhanh) chỉ ghi tên trần như
 * `n5-2017-07-m1-q3`; thư mục đặt file do script quyết định. Tên phải khác nhau
 * giữa các đề: app lưu file tải về theo đúng tên này và hiện nó trên thanh nghe.
 */

const fileOf = (name) => `${name}.mp3`;

const mapListening = (raw, mapName) => ({
  ...raw,
  sections: {
    ...raw.sections,
    choukai: (raw.sections?.choukai ?? []).map((group) => ({
      ...group,
      ...(group.group_audio && { group_audio: mapName(group.group_audio) }),
      questions: (group.questions ?? []).map((question) => ({
        ...question,
        ...(question.audio && { audio: mapName(question.audio) }),
      })),
    })),
  },
});

/** Tên các file nghe đề cần, mỗi file một lần. */
export const audioFilesOf = (raw) => {
  const files = new Set();
  mapListening(raw, (name) => files.add(fileOf(name)));
  return [...files];
};

/** Bản sao của đề với tên file nghe đổi thành đường dẫn công khai trong [publicFolder]. */
export const linkExamAudio = (raw, publicFolder) => mapListening(raw, (name) => `${publicFolder}/${fileOf(name)}`);
