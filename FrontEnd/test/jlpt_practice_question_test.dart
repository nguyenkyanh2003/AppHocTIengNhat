import 'package:apphoctiengnnhat/features/jlpt/models/jlpt_practice_question.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _question({String? audio, String? groupAudio}) => {
      'question_text': 'もんだい1・1ばん',
      'choices': ['1', '2', '3'],
      'correct_answer': 0,
      'audio': audio,
      'group_audio': groupAudio,
    };

void main() {
  test('câu nghe có đoạn riêng thì phát đoạn đó thay vì file chung của cả phần', () {
    final question = JlptPracticeQuestion.fromJson(
        _question(audio: '/uploads/DeThi/n5/m1-q1.mp3', groupAudio: '/uploads/DeThi/n5/full.mp3'));
    expect(question.audioUrl, endsWith('/uploads/DeThi/n5/m1-q1.mp3'));
    expect(question.choices, hasLength(3));
  });

  test('không có đoạn riêng thì dùng file chung; không có file nào thì không có nút nghe', () {
    expect(JlptPracticeQuestion.fromJson(_question(audio: '', groupAudio: '/a/full.mp3')).audioUrl, endsWith('/a/full.mp3'));
    expect(JlptPracticeQuestion.fromJson(_question()).audioUrl, isNull);
  });
}
