import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';

/// Một con số chạy từ 0 lên [value] một lần, khi nó hiện ra.
///
/// Dành cho **đỉnh** của một phiên học: XP vừa nhận ở màn hoàn thành bài. Con
/// số chạy lên là thứ duy nhất chuyển động ở đó — nếu mọi khối đều chạy thì
/// không khối nào còn là đỉnh.
///
/// Tắt chuyển động thì hiện luôn số cuối. Trình đọc màn hình cũng đọc số cuối,
/// không đọc từng bước đếm.
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
  });

  final int value;
  final TextStyle? style;

  /// Đặt trước số, ví dụ `+` của "+30".
  final String prefix;

  /// Đặt sau số, ví dụ ` XP`.
  final String suffix;

  String get _full => '$prefix$value$suffix';

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      label: _full,
      excludeSemantics: true,
      child: reduceMotion || value == 0
          ? Text(_full, style: style)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.toDouble()),
              duration: AppDurations.slow,
              curve: Curves.easeOutCubic,
              builder: (context, running, _) =>
                  Text('$prefix${running.round()}$suffix', style: style),
            ),
    );
  }
}
