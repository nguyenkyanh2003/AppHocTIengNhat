import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../../shared/models/xp_reward.dart';

/// Một đề trong danh sách luyện thi.
class JLPTExamBrief {
  const JLPTExamBrief({
    required this.id,
    required this.title,
    required this.level,
    this.description,
    this.year,
    this.month,
    this.timeLimit = 0,
    this.passScore = 0,
    this.totalScore = 0,
    this.totalQuestions = 0,
    this.scoreScale,
    this.lastResult,
  });

  final String id;
  final String title;
  final String level;
  final String? description;
  final int? year;
  final int? month;

  /// Phút.
  final int timeLimit;
  final int passScore;
  final int totalScore;
  final int totalQuestions;

  /// Thang chấm của đề (180 khi đủ phần); `null` khi server cũ không gửi.
  final JlptScoreScale? scoreScale;

  /// Kết quả gần nhất của người đang xem; `null` khi chưa thi đề này.
  final JLPTResult? lastResult;

  factory JLPTExamBrief.fromJson(JsonObject json) {
    final last = json['last_result'];
    return JLPTExamBrief(
      id: json['_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      level: json['level'] as String? ?? '',
      description: json['description'] as String?,
      year: (json['year'] as num?)?.toInt(),
      month: (json['month'] as num?)?.toInt(),
      timeLimit: _int(json['time_limit']),
      passScore: _int(json['pass_score']),
      totalScore: _int(json['total_score']),
      totalQuestions: _int(json['total_questions']),
      scoreScale: JlptScoreScale.tryParse(json['score_scale']),
      lastResult: last is Map ? JLPTResult.fromJson(Map<String, dynamic>.from(last)) : null,
    );
  }
}

/// Thang chấm của một đề trên thang JLPT thật: tối đa [max] (180 khi đề đủ
/// phần), đỗ từ [passMark]. Đề thiếu phần thì [missing] kể tên phần thiếu.
class JlptScoreScale {
  const JlptScoreScale({required this.max, required this.passMark, required this.complete, this.missing = const []});

  final int max;
  final int passMark;
  final bool complete;
  final List<String> missing;

  static JlptScoreScale? tryParse(Object? json) {
    if (json is! Map || _int(json['max']) <= 0) return null;
    return JlptScoreScale(
      max: _int(json['max']),
      passMark: _int(json['pass_mark']),
      complete: json['complete'] as bool? ?? false,
      missing: [for (final name in json['missing'] as List? ?? const []) '$name'],
    );
  }
}

class JLPTResult {
  const JLPTResult({required this.score, required this.isPassed, this.maxScore, this.completedAt});

  final int score;

  /// Thang của [score]; `null` ở lượt thi cũ, khi điểm còn là điểm thô.
  final int? maxScore;
  final bool isPassed;
  final DateTime? completedAt;

  factory JLPTResult.fromJson(JsonObject json) => JLPTResult(
        score: _int(json['score']),
        maxScore: (json['max_score'] as num?)?.toInt(),
        isPassed: json['is_passed'] as bool? ?? false,
        completedAt: DateTime.tryParse(json['completed_at'] as String? ?? ''),
      );
}

class JLPTQuestion {
  const JLPTQuestion({
    required this.mondai,
    required this.questionText,
    required this.choices,
    this.image,
    this.audio,
    this.correctAnswer,
    this.explanation,
  });

  final int mondai;
  final String questionText;
  final String? image;
  final String? audio;
  final List<String> choices;

  /// Chỉ có ở đáp án sau khi nộp; đề đang thi không gửi.
  final int? correctAnswer;
  final String? explanation;

  factory JLPTQuestion.fromJson(JsonObject json) => JLPTQuestion(
        mondai: _int(json['mondai']),
        questionText: json['question_text'] as String? ?? '',
        image: _asset(json['image']),
        audio: _asset(json['audio']),
        choices: [for (final choice in json['choices'] as List? ?? const []) '$choice'],
        correctAnswer: (json['correct_answer'] as num?)?.toInt(),
        explanation: json['explanation'] as String?,
      );
}

/// Nhóm câu dùng chung một đoạn đọc hoặc một bài nghe.
class JLPTGroupQuestion {
  const JLPTGroupQuestion({
    required this.mondai,
    required this.questions,
    this.groupContent,
    this.groupImage,
    this.groupAudio,
    this.transcript,
  });

  final int mondai;
  final String? groupContent;
  final String? groupImage;
  final String? groupAudio;
  final String? transcript;
  final List<JLPTQuestion> questions;

  factory JLPTGroupQuestion.fromJson(JsonObject json) => JLPTGroupQuestion(
        mondai: _int(json['mondai']),
        groupContent: json['group_content'] as String?,
        groupImage: _asset(json['group_image']),
        groupAudio: _asset(json['group_audio']),
        transcript: json['transcript'] as String?,
        questions: _listOf(json['questions'], JLPTQuestion.fromJson),
      );
}

/// Một đề đầy đủ bốn phần. Khi thi thì câu không kèm đáp án; khi xem đáp án
/// sau khi nộp thì có.
class JLPTExamDetail {
  const JLPTExamDetail({
    required this.id,
    required this.title,
    required this.level,
    this.timeLimit = 0,
    this.passScore = 0,
    this.totalScore = 0,
    this.mojiGoi = const [],
    this.bunpou = const [],
    this.dokkai = const [],
    this.choukai = const [],
  });

  final String id;
  final String title;
  final String level;

  /// Phút.
  final int timeLimit;
  final int passScore;
  final int totalScore;
  final List<JLPTQuestion> mojiGoi;
  final List<JLPTQuestion> bunpou;
  final List<JLPTGroupQuestion> dokkai;
  final List<JLPTGroupQuestion> choukai;

  /// Mọi câu theo đúng thứ tự trong đề: hai phần câu lẻ rồi câu trong từng nhóm.
  List<JLPTQuestion> get allQuestions => [
        ...mojiGoi,
        ...bunpou,
        for (final group in [...dokkai, ...choukai]) ...group.questions,
      ];

  /// Khoá bài làm của từng câu (`moji-0`, `dokkai-1-2`...), cùng thứ tự với
  /// [allQuestions]: câu thứ i trong đề có khoá `answerKeys[i]`.
  List<String> get answerKeys => [
        for (var i = 0; i < mojiGoi.length; i++) 'moji-$i',
        for (var i = 0; i < bunpou.length; i++) 'bunpou-$i',
        for (var g = 0; g < dokkai.length; g++)
          for (var q = 0; q < dokkai[g].questions.length; q++) 'dokkai-$g-$q',
        for (var g = 0; g < choukai.length; g++)
          for (var q = 0; q < choukai[g].questions.length; q++) 'choukai-$g-$q',
      ];

  factory JLPTExamDetail.fromJson(JsonObject json) {
    final sections = json['sections'] is Map ? Map<String, dynamic>.from(json['sections'] as Map) : const <String, dynamic>{};
    return JLPTExamDetail(
      id: json['_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      level: json['level'] as String? ?? '',
      timeLimit: _int(json['time_limit']),
      passScore: _int(json['pass_score']),
      totalScore: _int(json['total_score']),
      mojiGoi: _listOf(sections['moji_goi'], JLPTQuestion.fromJson),
      bunpou: _listOf(sections['bunpou'], JLPTQuestion.fromJson),
      dokkai: _listOf(sections['dokkai'], JLPTGroupQuestion.fromJson),
      choukai: _listOf(sections['choukai'], JLPTGroupQuestion.fromJson),
    );
  }
}

/// Một phần của bài thi trên thang JLPT thật (Kiến thức ngôn ngữ, Đọc hiểu,
/// Nghe hiểu; N4–N5 gộp hai phần đầu). [score] là `null` khi đề không có phần này.
class JlptScorePart {
  const JlptScorePart({
    required this.key,
    required this.label,
    required this.score,
    required this.max,
    required this.min,
    required this.available,
    required this.reachedMin,
  });

  final String key;
  final String label;
  final int? score;
  final int max;

  /// Điểm sàn: dưới mức này là trượt dù tổng đủ.
  final int min;
  final bool available;
  final bool reachedMin;

  factory JlptScorePart.fromJson(JsonObject json) => JlptScorePart(
        key: json['key'] as String? ?? '',
        label: json['label'] as String? ?? '',
        score: (json['score'] as num?)?.toInt(),
        max: _int(json['max']),
        min: _int(json['min']),
        available: json['available'] as bool? ?? false,
        reachedMin: json['reached_min'] as bool? ?? false,
      );
}

/// Điểm một lượt thi do server chấm, đã quy về thang 180 kèm điểm sàn.
class JLPTSubmitResult {
  const JLPTSubmitResult({
    required this.totalScore,
    required this.passed,
    required this.duration,
    this.maxScore = 180,
    this.passMark = 0,
    this.complete = true,
    this.parts = const [],
    this.xp,
  });

  /// Tổng trên thang [maxScore].
  final int totalScore;
  final int maxScore;

  /// Điểm đỗ trên cùng thang.
  final int passMark;

  /// `false` khi đề thiếu phần (đề luyện chưa có phần Nghe): thang co lại.
  final bool complete;
  final List<JlptScorePart> parts;
  final bool passed;

  /// Giây.
  final int duration;

  /// XP lượt thi này nhận; `null` khi phản hồi không kèm.
  final XpReward? xp;

  /// Phần có điểm nhưng dưới điểm sàn — lý do trượt dù tổng đủ.
  List<JlptScorePart> get belowMin => [
        for (final part in parts)
          if (part.available && !part.reachedMin) part,
      ];

  factory JLPTSubmitResult.fromJson(JsonObject json) => JLPTSubmitResult(
        totalScore: _int(json['total_score']),
        maxScore: _int(json['max_score'] ?? 180),
        passMark: _int(json['pass_mark']),
        complete: json['complete'] as bool? ?? true,
        parts: _listOf(json['parts'], JlptScorePart.fromJson),
        passed: json['passed'] as bool? ?? false,
        duration: _int(json['duration']),
        xp: XpReward.fromJson(json['xp']),
      );
}

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

String? _asset(Object? value) => value is String && value.isNotEmpty ? ApiClient.resolveAssetUrl(value) : null;

List<T> _listOf<T>(Object? value, T Function(JsonObject json) fromJson) => [
      for (final item in value as List? ?? const [])
        if (item is Map) fromJson(Map<String, dynamic>.from(item)),
    ];
