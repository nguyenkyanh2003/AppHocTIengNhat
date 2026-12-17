import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../../exercise/models/exercise.dart';
import '../../lessons/models/lesson.dart';
import '../../lessons/models/lesson_level.dart';
import '../models/admin_exercise.dart';

/// Một đáp án đang soạn. [id] rỗng là đáp án mới.
class AnswerDraft {
  AnswerDraft([Answer? source])
      : id = source?.id ?? '',
        content = TextEditingController(text: source?.content);

  final String id;
  final TextEditingController content;
}

/// Một câu hỏi đang soạn. [id] rỗng là câu mới.
class QuestionDraft {
  QuestionDraft.blank()
      : id = '',
        content = TextEditingController(),
        explanation = TextEditingController(),
        answers = [for (var i = 0; i < 4; i++) AnswerDraft()];

  QuestionDraft.from(Question source)
      : id = source.id,
        content = TextEditingController(text: source.content),
        explanation = TextEditingController(text: source.explanation),
        answers = [for (final answer in source.answers) AnswerDraft(answer)] {
    final index = source.answers.indexWhere((answer) => answer.isCorrect);
    if (index >= 0) correct = answers[index];
  }

  static const minAnswers = 2;
  static const maxAnswers = 4;

  final String id;
  final TextEditingController content;
  final TextEditingController explanation;
  final List<AnswerDraft> answers;
  final _removed = <AnswerDraft>[];

  /// Đáp án đúng; `null` khi chưa chọn.
  AnswerDraft? correct;

  void addAnswer() => answers.add(AnswerDraft());

  /// Ô nhập của đáp án bị bỏ chỉ huỷ cùng câu: widget của nó còn sống tới lần dựng sau.
  void removeAnswer(AnswerDraft answer) {
    answers.remove(answer);
    _removed.add(answer);
    if (correct == answer) correct = null;
  }

  /// Điều còn thiếu của câu này, hoặc `null` khi lưu được.
  String? get problem {
    final texts = [for (final answer in answers) answer.content.text.trim()];
    if (content.text.trim().isEmpty) return 'Chưa có nội dung câu hỏi.';
    if (texts.any((text) => text.isEmpty)) return 'Còn đáp án để trống.';
    if (texts.toSet().length < texts.length) return 'Hai đáp án trùng nhau.';
    if (correct == null) return 'Chưa chọn đáp án đúng.';
    return null;
  }

  Question toQuestion() => Question(
        id: id,
        content: content.text.trim(),
        explanation: explanation.text.trim(),
        answers: [
          for (final answer in answers)
            Answer(id: answer.id, content: answer.content.text.trim(), isCorrect: answer == correct),
        ],
      );

  void dispose() {
    content.dispose();
    explanation.dispose();
    for (final answer in [...answers, ..._removed]) {
      answer.content.dispose();
    }
  }
}

/// Bài tập đang soạn: giữ ô nhập của cả bài, kể cả câu hỏi đang thu gọn.
class AdminExerciseDraft {
  AdminExerciseDraft(AdminExercise source)
      : title = TextEditingController(text: source.definition.title),
        description = TextEditingController(text: source.definition.description),
        timeLimit = TextEditingController(text: '${source.definition.timeLimit}'),
        passScore = TextEditingController(text: '${source.definition.passScore}'),
        type = exerciseTypes.contains(source.definition.type) ? source.definition.type : exerciseTypes.last,
        level = kJlptLevels.contains(source.definition.level) ? source.definition.level : kJlptLevels.first,
        lessonId = source.definition.lessonId.isEmpty ? null : source.definition.lessonId,
        lessonTitle = source.lessonTitle,
        isActive = source.isActive,
        questions = [for (final question in source.definition.questions) QuestionDraft.from(question)] {
    _saved = _snapshot;
  }

  /// Số câu tối đa server nhận.
  static const maxQuestions = 100;

  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController timeLimit;
  final TextEditingController passScore;
  final List<QuestionDraft> questions;
  final _removed = <QuestionDraft>[];
  String type;
  String level;
  String? lessonId;
  String lessonTitle;
  bool isActive;
  late final String _saved;

  /// Có gì khác với bản lúc mở form.
  bool get isChanged => _snapshot != _saved;

  String get _snapshot => jsonEncode(toDraft().toJson());

  /// Bài tập đi theo cấp của bài học, nên chọn bài học thì đổi cấp theo.
  void selectLesson(Lesson? lesson) {
    if (lesson == null) return;
    lessonId = lesson.id;
    lessonTitle = lesson.title;
    if (kJlptLevels.contains(lesson.level)) level = lesson.level;
  }

  QuestionDraft addQuestion() {
    final question = QuestionDraft.blank();
    questions.add(question);
    return question;
  }

  void removeQuestion(QuestionDraft question) {
    questions.remove(question);
    _removed.add(question);
  }

  ExerciseDraft toDraft() => ExerciseDraft(
        lessonId: lessonId ?? '',
        title: title.text.trim(),
        type: type,
        level: level,
        description: description.text.trim(),
        timeLimit: int.tryParse(timeLimit.text.trim()) ?? 0,
        passScore: int.tryParse(passScore.text.trim()) ?? 0,
        isActive: isActive,
        questions: [for (final question in questions) question.toQuestion()],
      );

  void dispose() {
    for (final controller in [title, description, timeLimit, passScore]) {
      controller.dispose();
    }
    for (final question in [...questions, ..._removed]) {
      question.dispose();
    }
  }
}
