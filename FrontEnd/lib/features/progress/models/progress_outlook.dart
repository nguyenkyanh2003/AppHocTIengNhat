import '../../../core/network/api_envelope.dart';
import '../../jlpt/models/jlpt_models.dart';

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

/// `YYYY-MM-DD` theo lịch Việt Nam → ngày (không giờ) để đặt nhãn thứ.
DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value) : null;

Iterable<JsonObject> _rows(Object? value) => value is List ? value.whereType<JsonObject>() : const [];

/// Một ngày trên cột XP: XP từ hoạt động học, có đạt mục tiêu ngày không.
class XpDay {
  const XpDay({required this.date, required this.xp, required this.reached});

  final DateTime date;
  final int xp;
  final bool reached;
}

/// XP bảy ngày gần nhất (tính cả hôm nay) so với mục tiêu ngày đang áp dụng.
class WeekXp {
  const WeekXp({required this.goalXp, required this.days});

  final int goalXp;
  final List<XpDay> days;

  int get total => days.fold(0, (sum, day) => sum + day.xp);
  int get reachedDays => days.where((day) => day.reached).length;

  static WeekXp? fromJson(Object? json) {
    if (json is! JsonObject) return null;
    final days = [
      for (final day in _rows(json['days']))
        if (_date(day['date']) case final date?)
          XpDay(date: date, xp: _int(day['xp']), reached: day['reached'] == true),
    ];
    return days.isEmpty ? null : WeekXp(goalXp: _int(json['goal_xp']), days: days);
  }
}

/// Số thẻ đến hạn của một ngày tới; ngày đầu là hôm nay, gồm cả thẻ quá hạn.
class ForecastDay {
  const ForecastDay({required this.date, required this.count});

  final DateTime date;
  final int count;
}

class ReviewForecast {
  const ReviewForecast({required this.days});

  final List<ForecastDay> days;

  int get total => days.fold(0, (sum, day) => sum + day.count);

  static ReviewForecast? fromJson(Object? json) {
    if (json is! JsonObject) return null;
    final days = [
      for (final day in _rows(json['days']))
        if (_date(day['date']) case final date?) ForecastDay(date: date, count: _int(day['count'])),
    ];
    return days.isEmpty ? null : ReviewForecast(days: days);
  }
}

/// Lượt thi thử JLPT gần nhất, đã quy về thang 180 kèm điểm sàn từng phần.
class LatestJlpt {
  const LatestJlpt({
    required this.examId,
    required this.title,
    required this.level,
    required this.takenAt,
    required this.totalScore,
    required this.maxScore,
    required this.passMark,
    required this.passed,
    required this.parts,
  });

  final String examId;
  final String title;
  final String level;
  final DateTime? takenAt;
  final int totalScore;
  final int maxScore;
  final int passMark;
  final bool passed;
  final List<JlptScorePart> parts;

  static LatestJlpt? fromJson(Object? json) {
    if (json is! JsonObject) return null;
    return LatestJlpt(
      examId: json['exam_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      level: json['level'] as String? ?? '',
      takenAt: DateTime.tryParse(json['taken_at'] as String? ?? '')?.toLocal(),
      totalScore: _int(json['total_score']),
      maxScore: _int(json['max_score']),
      passMark: _int(json['pass_mark']),
      passed: json['passed'] == true,
      parts: [
        for (final part in _rows(json['parts'])) JlptScorePart.fromJson(part),
      ],
    );
  }
}
