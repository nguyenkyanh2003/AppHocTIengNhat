import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_done.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/srs_card.dart';
import '../models/srs_progress.dart';
import '../models/srs_tally.dart';
import 'srs_forecast_view.dart';

/// Kết thúc phiên ôn: số liệu của phiên, phân bố hộp và số thẻ còn đến hạn.
///
/// Phiên có thể dừng khi vẫn còn thẻ đến hạn (người học đã bỏ qua chúng),
/// nên số còn lại được nói rõ kèm nút mở phiên mới — phiên mới gặp lại thẻ đã
/// bỏ qua.
///
/// Ôn xong thì Yuzu ra chúc mừng; không có thẻ nào đến hạn thì không có gì để
/// ăn mừng, chỗ đó là một biểu tượng lịch và một câu chỉ đường.
class SrsSessionSummary extends StatelessWidget {
  const SrsSessionSummary({
    super.key,
    required this.tally,
    required this.stats,
    required this.onRestart,
    required this.onDone,
    this.undo,
  });

  final SrsTally tally;
  final ViewState<SrsStats> stats;
  final VoidCallback onRestart;
  final VoidCallback onDone;

  /// Nút hoàn tác thẻ cuối phiên khi lượt chấm của nó còn chờ gửi.
  final Widget? undo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final remaining = stats.valueOrNull?.dueCount ?? 0;
    final body = AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.45);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (undo case final undo?) ...[undo, AppGap.sm],
        if (tally.isEmpty) ...[
          const Center(
            child: YuzuMascot(pose: YuzuPose.sleep, size: 150, semanticLabel: 'Mèo Yuzu đang ngủ: chưa có thẻ nào'),
          ),
          const SizedBox(height: AppSpacing.md),
          const DoneHeadline(title: 'Không có thẻ nào đến hạn'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Đánh dấu "Đã học" ở một từ vựng, "Thêm vào ôn tập" ở một chữ Kanji, '
            'hoặc đưa câu sai vào lịch ôn sau khi làm bài tập.',
            style: body,
            textAlign: TextAlign.center,
          ),
        ] else ...[
          const DoneHero(pose: YuzuPose.cheer, stamp: '復', height: 240),
          const DoneHeadline(kicker: 'Ôn tập hôm nay', title: 'Xong phiên ôn tập'),
          const SizedBox(height: 18),
          DoneStatRow(stats: [
            DoneStat('${tally.remembered}', 'Nhớ'),
            DoneStat('${tally.forgotten}', 'Chưa nhớ'),
            DoneStat('${tally.skipped}', 'Bỏ qua'),
            if (tally.reset > 0) DoneStat('${tally.reset}', 'Đặt lại'),
            if (tally.removed > 0) DoneStat('${tally.removed}', 'Đã xoá'),
          ]),
        ],
        if (stats.valueOrNull case final value?) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Thẻ theo hộp'),
          const SizedBox(height: AppSpacing.sm),
          CozyPanel(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
            child: Column(
              children: [
                for (var box = 1; box <= SrsProgress.maxBox; box++)
                  _BoxRow(box: box, count: value.byBox[box] ?? 0, total: value.totalCards),
              ],
            ),
          ),
          if (!value.forecast.isEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            SrsForecastView(forecast: value.forecast),
          ],
        ],
        const SizedBox(height: AppSpacing.xl),
        if (remaining > 0) ...[
          Text('Còn $remaining thẻ đến hạn bạn đã bỏ qua.', style: body, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          CozyPrimaryButton(label: 'Mở phiên mới', leadingIcon: CozyIcon.undo, onPressed: onRestart),
          const SizedBox(height: 10),
          CozyOutlineButton(label: 'Về trang ôn tập', height: 54, onPressed: onDone),
        ] else
          CozyPrimaryButton(label: 'Về trang ôn tập', onPressed: onDone),
      ],
    );
  }
}

class _BoxRow extends StatelessWidget {
  const _BoxRow({required this.box, required this.count, required this.total});

  final int box;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text('Hộp $box', style: style)),
          Expanded(child: SoftProgressBar(value: total == 0 ? 0 : count / total, fill: AppColors.progress)),
          SizedBox(
            width: 40,
            child: Text('$count',
                textAlign: TextAlign.end,
                style: AppTypography.ui(size: 13, weight: FontWeight.w800, color: colors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
