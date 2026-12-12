import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Một bài thi JLPT đang làm dở: đủ để mở lại đề và làm tiếp đúng lượt thi đó.
class JlptExamDraft {
  const JlptExamDraft({
    required this.examId,
    required this.attemptId,
    required this.answers,
    required this.secondsLeft,
    required this.savedAt,
  });

  final String examId;

  /// Giữ nguyên mã lượt thi: làm tiếp rồi nộp vẫn là một lượt, server không chấm hai lần.
  final String attemptId;
  final Map<String, int> answers;
  final int secondsLeft;
  final DateTime savedAt;

  Map<String, Object> toJson() => {
        'attempt_id': attemptId,
        'answers': answers,
        'seconds_left': secondsLeft,
        'saved_at': savedAt.toIso8601String(),
      };

  /// `null` khi bản lưu hỏng hoặc thiếu trường: coi như không có nháp.
  static JlptExamDraft? fromJson(String examId, Object? json) {
    if (json is! Map) return null;
    final attemptId = json['attempt_id'];
    final answers = json['answers'];
    final secondsLeft = json['seconds_left'];
    final savedAt = DateTime.tryParse('${json['saved_at']}');
    if (attemptId is! String || answers is! Map || secondsLeft is! int || savedAt == null) return null;
    return JlptExamDraft(
      examId: examId,
      attemptId: attemptId,
      answers: {
        for (final entry in answers.entries)
          if (entry.value is int) '${entry.key}': entry.value as int,
      },
      secondsLeft: secondsLeft,
      savedAt: savedAt,
    );
  }
}

/// Nơi giữ bài thi làm dở.
///
/// Lưu nháp là việc phụ: bộ nhớ máy lỗi thì bài thi vẫn chạy bình thường, chỉ
/// là thoát ra rồi không làm tiếp được. Vì vậy các hàm ở đây không ném lỗi.
abstract interface class JlptDraftStore {
  Future<JlptExamDraft?> read(String examId);
  Future<void> write(JlptExamDraft draft);
  Future<void> remove(String examId);

  /// Xoá mọi nháp — khi đăng xuất, để người dùng sau trên cùng máy không thấy bài làm của người trước.
  Future<void> clear();
}

/// Lưu vào bộ nhớ máy (SharedPreferences; trên web là localStorage), nên vẫn
/// còn khi app bị tắt giữa lúc thi.
class LocalJlptDraftStore implements JlptDraftStore {
  LocalJlptDraftStore({Future<SharedPreferences> Function()? preferences, DateTime Function()? now})
      : _preferences = preferences ?? SharedPreferences.getInstance,
        _now = now ?? DateTime.now;

  static const _prefix = 'jlpt_draft_';

  /// Nháp cũ hơn chừng này coi như đã bỏ dở hẳn.
  static const maxAge = Duration(days: 7);

  final Future<SharedPreferences> Function() _preferences;
  final DateTime Function() _now;

  @override
  Future<JlptExamDraft?> read(String examId) => _safely(() async {
        final prefs = await _preferences();
        final raw = prefs.getString('$_prefix$examId');
        if (raw == null) return null;
        final draft = JlptExamDraft.fromJson(examId, jsonDecode(raw));
        if (draft == null || _now().difference(draft.savedAt) > maxAge) {
          await prefs.remove('$_prefix$examId');
          return null;
        }
        return draft;
      });

  @override
  Future<void> write(JlptExamDraft draft) => _safely(() async {
        final prefs = await _preferences();
        await prefs.setString('$_prefix${draft.examId}', jsonEncode(draft.toJson()));
      });

  @override
  Future<void> remove(String examId) => _safely(() async {
        final prefs = await _preferences();
        await prefs.remove('$_prefix$examId');
      });

  @override
  Future<void> clear() => _safely(() async {
        final prefs = await _preferences();
        for (final key in prefs.getKeys().where((key) => key.startsWith(_prefix)).toList()) {
          await prefs.remove(key);
        }
      });

  Future<T?> _safely<T>(Future<T?> Function() action) async {
    try {
      return await action();
    } catch (error) {
      debugPrint('Không đọc/ghi được nháp bài thi JLPT: $error');
      return null;
    }
  }
}

/// Giữ nháp trong bộ nhớ của tiến trình — cho test.
class MemoryJlptDraftStore implements JlptDraftStore {
  final Map<String, JlptExamDraft> drafts = {};

  @override
  Future<JlptExamDraft?> read(String examId) async => drafts[examId];

  @override
  Future<void> write(JlptExamDraft draft) async => drafts[draft.examId] = draft;

  @override
  Future<void> remove(String examId) async => drafts.remove(examId);

  @override
  Future<void> clear() async => drafts.clear();
}
