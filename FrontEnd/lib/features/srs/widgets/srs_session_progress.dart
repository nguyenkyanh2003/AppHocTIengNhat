import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/calm_colors.dart';

/// Vị trí trong phiên ôn: thẻ thứ mấy trên tổng số thẻ của đợt, và còn bao
/// nhiêu thẻ đến hạn ngoài đợt này.
///
/// Trước đây chỗ này là một dòng chữ (`Thẻ 3 · còn 12 thẻ trong đợt`). Một
/// dòng chữ không trả lời được "còn bao lâu nữa" trong nửa giây — thanh chạy
/// thì trả lời được, và nó nhích lên sau mỗi thẻ nên phiên ôn có nhịp.
class SrsSessionProgress extends StatelessWidget {
  const SrsSessionProgress({
    super.key,
    required this.handled,
    required this.queued,
    this.due,
  });

  /// Số thẻ đã xử lý trong phiên (nhớ, chưa nhớ, bỏ qua, xoá).
  final int handled;

  /// Số thẻ còn lại trong đợt, kể cả thẻ đang mở.
  final int queued;

  /// Tổng số thẻ còn đến hạn theo lịch, `null` khi chưa đọc được.
  final int? due;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final total = handled + queued;
    final position = total == 0 ? 0 : handled + 1;
    final ratio = total == 0 ? 0.0 : handled / total;

    return Semantics(
      label: 'Thẻ $position trên $total của đợt này',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Thẻ $position / $total', style: textTheme.titleSmall),
              ),
              // `Flexible` để hàng xuống dòng khi người học phóng cỡ chữ, thay
              // vì tràn ra khỏi màn 320px.
              if (due != null)
                Flexible(
                  child: Text('$due thẻ đến hạn',
                      textAlign: TextAlign.end, style: textTheme.bodySmall),
                ),
            ],
          ),
          AppGap.sm,
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: ratio),
              duration: reduceMotion ? Duration.zero : AppDurations.normal,
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: calm.cardBorder,
                valueColor: AlwaysStoppedAnimation(calm.sage),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
