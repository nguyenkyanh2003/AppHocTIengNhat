import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/srs_progress.dart';

/// Vị trí trong phiên ôn: thẻ thứ mấy trên tổng số thẻ của đợt, và còn bao
/// nhiêu thẻ đến hạn ngoài đợt này. Thanh mảnh nhích lên sau mỗi thẻ nên phiên
/// ôn có nhịp.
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
    final colors = context.colors;
    final total = handled + queued;
    final position = total == 0 ? 0 : handled + 1;
    final ratio = total == 0 ? 0.0 : handled / total;
    final small = AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Thẻ $position trên $total của đợt này',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Wrap: chữ phóng to thì hai nhãn xuống dòng thay vì tràn màn 320px.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpacing.sm,
                children: [
                  Text('Thẻ $position / $total',
                      style: AppTypography.ui(
                          size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
                  if (due != null) Text('$due thẻ đến hạn', style: small),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              SoftProgressBar(value: ratio, fill: AppColors.progress, height: 6),
            ],
          ),
        ),
      ],
    );
  }
}

/// Hộp ôn năm ngăn trên nền cát; ngăn của thẻ đang mở có viền xanh, kèm một
/// dòng nói "Nhớ" sẽ đẩy thẻ lên ngăn nào.
class SrsBoxStrip extends StatelessWidget {
  const SrsBoxStrip({super.key, required this.box});

  final int box;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _strip(colors),
        const SizedBox(height: AppSpacing.sm),
        Text(
          box >= SrsProgress.maxBox
              ? 'Thẻ này ở hộp cuối · nhớ thì giữ nhịp 30 ngày'
              : 'Thẻ này ở hộp $box · nhớ thì lên hộp ${box + 1}',
          style: AppTypography.ui(size: 13, weight: FontWeight.w600, color: colors.textSecondary),
        ),
      ],
    );
  }

  Widget _strip(AppThemeColors colors) {
    return Semantics(
      label: 'Hộp ôn tập 5 ngăn, thẻ đang ở ngăn $box',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: colors.sand, borderRadius: BorderRadius.circular(14)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var n = 1; n <= SrsProgress.maxBox; n++) ...[
                if (n > 1) const SizedBox(width: 5),
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 50),
                    padding: const EdgeInsets.fromLTRB(2, 5, 2, 4),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: n == box ? colors.action : Colors.transparent, width: 2),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Xấp thẻ nhỏ trong ngăn: ngăn đầu dày, ngăn cuối mỏng.
                        FractionallySizedBox(
                          widthFactor: 0.64,
                          child: Container(
                            height: 4.0 + (SrsProgress.maxBox - n + 1) * 3,
                            decoration: BoxDecoration(
                              color: colors.surfaceVariant,
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: colors.border),
                              // Mép dưới dày như gáy một xấp thẻ.
                              boxShadow: [BoxShadow(color: colors.border, offset: const Offset(0, 2))],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('${SrsProgress.intervalDaysByBox[n]} ngày',
                            textAlign: TextAlign.center,
                            style: AppTypography.ui(size: 11, weight: FontWeight.w800, color: colors.textPrimary)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
