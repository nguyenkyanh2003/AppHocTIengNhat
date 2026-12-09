import '../../../core/network/api_client.dart';
import '../../../shared/models/xp_reward.dart';

String? _text(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int _int(Object? value, [int fallback = 0]) => (value as num?)?.toInt() ?? fallback;

/// Một phần của câu có furigana: mặt chữ và cách đọc (kana thì [reading] rỗng).
typedef RubyPart = ({String base, String? reading});

/// Tách `{魚|さかな}、好きですか` thành các phần; chuỗi không có `{` là một phần.
List<RubyPart> rubyParts(String markup) => [
      for (final match in RegExp(r'\{([^|{}]*)\|([^{}]*)\}|([^{}]+)').allMatches(markup))
        if (match.group(3) case final plain?)
          (base: plain, reading: null)
        else
          (base: match.group(1)!, reading: match.group(2)),
    ];

/// Một bài nghe trong danh sách: một hoạt động 聞きましょう của giáo trình
/// いろどり, gồm vài đoạn ngắn cùng một tình huống, kèm kết quả tốt nhất.
class ListeningTrack {
  const ListeningTrack({
    required this.id,
    required this.book,
    required this.lesson,
    required this.lessonTitleJa,
    required this.lessonTitleVi,
    required this.topic,
    required this.topicJa,
    required this.topicVi,
    required this.topicMark,
    required this.titleJa,
    required this.titleVi,
    required this.clipCount,
    this.bestScore,
    this.attempts = 0,
    this.passed = false,
  });

  factory ListeningTrack.fromJson(Map<String, dynamic> json) => ListeningTrack(
        id: json['id']?.toString() ?? '',
        book: json['book']?.toString() ?? 'starter',
        lesson: _int(json['lesson']),
        lessonTitleJa: json['lesson_title_ja']?.toString() ?? '',
        lessonTitleVi: json['lesson_title_vi']?.toString() ?? '',
        topic: _int(json['topic']),
        topicJa: json['topic_ja']?.toString() ?? '',
        topicVi: json['topic_vi']?.toString() ?? '',
        topicMark: _text(json['topic_mark']) ?? '聞',
        titleJa: json['title_ja']?.toString() ?? '',
        titleVi: json['title_vi']?.toString() ?? '',
        clipCount: _int(json['clip_count']),
        bestScore: (json['best_score'] as num?)?.toInt(),
        attempts: _int(json['attempts']),
        passed: json['passed'] == true,
      );

  final String id;

  /// `starter`, `elementary1`, `elementary2` — xem `kListeningBooks`.
  final String book;
  final int lesson;
  final String lessonTitleJa;
  final String lessonTitleVi;

  /// Số chủ đề trong quyển (1–9), mỗi chủ đề hai bài.
  final int topic;
  final String topicJa;
  final String topicVi;

  /// Chữ Hán đại diện chủ đề (食, 店, 旅…).
  final String topicMark;
  final String titleJa;
  final String titleVi;
  final int clipCount;

  /// Điểm cao nhất (0–100); `null` khi chưa nghe lần nào.
  final int? bestScore;
  final int attempts;
  final bool passed;
}

/// Một câu trong lời thoại.
class ListeningLine {
  const ListeningLine({required this.index, required this.text, required this.ruby, this.speaker});

  factory ListeningLine.fromJson(Map<String, dynamic> json) => ListeningLine(
        index: _int(json['index']),
        speaker: _text(json['speaker']),
        text: json['text']?.toString() ?? '',
        ruby: _text(json['ruby']) ?? json['text']?.toString() ?? '',
      );

  final int index;

  /// Tên người nói (vai đã dịch sang tiếng Việt); `null` với thông báo.
  final String? speaker;
  final String text;

  /// Câu có furigana dạng `{魚|さかな}`.
  final String ruby;
}

/// Một đoạn nghe: một file âm thanh và lời thoại của nó.
class ListeningClip {
  const ListeningClip({required this.index, required this.url, required this.lines, this.code = ''});

  factory ListeningClip.fromJson(Map<String, dynamic> json) => ListeningClip(
        index: _int(json['index']),
        code: json['code']?.toString() ?? '',
        url: json['url']?.toString() ?? '',
        lines: [
          for (final line in json['lines'] as List? ?? const [])
            if (line is Map) ListeningLine.fromJson(Map<String, dynamic>.from(line)),
        ],
      );

  final int index;

  /// Số hiệu trong giáo trình (`05-01`).
  final String code;
  final String url;
  final List<ListeningLine> lines;

  /// URL đầy đủ để trình phát mở được trên cả web lẫn thiết bị.
  String get playbackUrl => ApiClient.resolveAssetUrl(url) ?? url;
}

/// Từ cần chú ý trước khi nghe: chữ Hán và cách đọc.
typedef ListeningKeyword = ({String word, String reading});

/// Các dạng câu hỏi. Dạng nào xuất hiện tuỳ đoạn nghe: đoạn có con số thì
/// hỏi số, có tên người thì hỏi ai nói, hội thoại nhiều lượt thì hỏi câu mở đầu.
enum ListeningQuestionType {
  gist('gist', 'Ý chính', japanese: false),
  hearSentence('hear_sentence', 'Nghe câu', japanese: true),
  fillBlank('fill_blank', 'Điền từ', japanese: true),
  number('number', 'Con số', japanese: true),
  response('response', 'Đáp lời', japanese: true),
  speaker('speaker', 'Ai nói', japanese: false),
  opening('opening', 'Câu mở đầu', japanese: true);

  const ListeningQuestionType(this.code, this.label, {required this.japanese});

  final String code;
  final String label;

  /// Phương án là chữ Nhật.
  final bool japanese;

  static ListeningQuestionType fromCode(Object? code) =>
      values.firstWhere((type) => type.code == code, orElse: () => ListeningQuestionType.hearSentence);
}

/// Chỗ của một câu thoại: đoạn thứ [clip], câu thứ [index].
typedef ListeningLineRef = ({int clip, int index});

ListeningLineRef? _lineRef(Object? json) =>
    json is Map ? (clip: _int(json['clip']), index: _int(json['index'])) : null;

/// Một câu hỏi của lượt nghe. Không kèm đáp án: server chấm lúc nộp.
class ListeningQuestion {
  const ListeningQuestion({
    required this.id,
    required this.type,
    required this.prompt,
    required this.clip,
    required this.choices,
    this.text,
    this.line,
  });

  factory ListeningQuestion.fromJson(Map<String, dynamic> json) => ListeningQuestion(
        id: json['id']?.toString() ?? '',
        type: ListeningQuestionType.fromCode(json['type']),
        prompt: json['prompt']?.toString() ?? '',
        clip: _int(json['clip']),
        text: _text(json['text']),
        choices: [for (final choice in json['choices'] as List? ?? const []) choice.toString()],
        line: _lineRef(json['line']),
      );

  final String id;
  final ListeningQuestionType type;
  final String prompt;

  /// Đoạn cần nghe để trả lời.
  final int clip;

  /// Câu đi kèm đề (có furigana): câu có chỗ trống, hoặc câu cần tìm lời đáp / người nói.
  final String? text;
  final List<String> choices;
  final ListeningLineRef? line;
}

/// Một lượt nghe: bài nghe, các đoạn (lời thoại chỉ hiện sau khi nộp), từ cần chú ý và câu hỏi.
class ListeningSession {
  const ListeningSession({
    required this.track,
    required this.seed,
    required this.clips,
    required this.questions,
    this.keywords = const [],
  });

  factory ListeningSession.fromJson(Map<String, dynamic> json) => ListeningSession(
        track: ListeningTrack.fromJson(json),
        seed: _int(json['seed']),
        keywords: [
          for (final word in json['keywords'] as List? ?? const [])
            if (word is Map) (word: word['word']?.toString() ?? '', reading: word['reading']?.toString() ?? ''),
        ],
        clips: [
          for (final clip in json['clips'] as List? ?? const [])
            if (clip is Map) ListeningClip.fromJson(Map<String, dynamic>.from(clip)),
        ],
        questions: [
          for (final question in json['questions'] as List? ?? const [])
            if (question is Map) ListeningQuestion.fromJson(Map<String, dynamic>.from(question)),
        ],
      );

  final ListeningTrack track;

  /// Hạt giống server dùng để sinh bộ câu hỏi; gửi lại khi nộp để server chấm.
  final int seed;
  final List<ListeningKeyword> keywords;
  final List<ListeningClip> clips;
  final List<ListeningQuestion> questions;

  ListeningClip? clipAt(int index) => index >= 0 && index < clips.length ? clips[index] : null;

  ListeningLine? lineAt(ListeningLineRef? ref) {
    final lines = ref == null ? null : clipAt(ref.clip)?.lines;
    return lines == null || ref!.index < 0 || ref.index >= lines.length ? null : lines[ref.index];
  }
}

/// Kết quả chấm một câu.
class ListeningReview {
  const ListeningReview({required this.questionId, required this.answer, required this.correct, this.choice});

  factory ListeningReview.fromJson(Map<String, dynamic> json) => ListeningReview(
        questionId: json['question_id']?.toString() ?? '',
        answer: _int(json['answer']),
        choice: (json['choice'] as num?)?.toInt(),
        correct: json['correct'] == true,
      );

  final String questionId;

  /// Vị trí đáp án đúng trong `choices` của câu hỏi.
  final int answer;

  /// Phương án người học chọn; `null` khi bỏ trống.
  final int? choice;
  final bool correct;
}

/// Kết quả một lượt nghe do server chấm.
class ListeningResult {
  const ListeningResult({
    required this.id,
    required this.trackId,
    required this.score,
    required this.correctCount,
    required this.totalQuestions,
    required this.passed,
    required this.review,
    this.xp,
  });

  factory ListeningResult.fromJson(Map<String, dynamic> json) => ListeningResult(
        id: json['_id']?.toString() ?? '',
        trackId: json['track_id']?.toString() ?? '',
        score: _int(json['score']),
        correctCount: _int(json['correct_count']),
        totalQuestions: _int(json['total_questions']),
        passed: json['passed'] == true,
        review: [
          for (final item in json['review'] as List? ?? const [])
            if (item is Map) ListeningReview.fromJson(Map<String, dynamic>.from(item)),
        ],
        xp: XpReward.fromJson(json['xp']),
      );

  final String id;
  final String trackId;
  final int score;
  final int correctCount;
  final int totalQuestions;
  final bool passed;
  final List<ListeningReview> review;
  final XpReward? xp;

  ListeningReview? reviewOf(String questionId) =>
      review.where((item) => item.questionId == questionId).firstOrNull;
}
