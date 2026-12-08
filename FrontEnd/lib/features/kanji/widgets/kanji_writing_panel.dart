import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/yuzu_mascot.dart';
import '../models/stroke_matcher.dart';
import '../providers/kanji_writing_provider.dart';

/// Chọn mức luyện viết: tô theo mẫu, có gợi ý điểm đặt bút, tự viết.
class WritingModeSelector extends StatelessWidget {
  const WritingModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiWritingProvider>();
    return CozySegmentTabs<WritingMode>(
      expand: true,
      semanticLabel: 'Mức luyện viết',
      options: const [
        (WritingMode.trace, 'Tô theo'),
        (WritingMode.guided, 'Gợi ý'),
        (WritingMode.free, 'Tự viết'),
      ],
      selected: provider.mode,
      onChanged: provider.setMode,
    );
  }
}

/// Dòng trạng thái trên ô viết: đang ở nét nào, nét vừa rồi sai ra sao.
class WritingStatus extends StatelessWidget {
  const WritingStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiWritingProvider>();
    final colors = context.colors;
    final accent = colors.readable(AppColors.kanjiCoral);

    final (String text, Color color) = switch (provider) {
      _ when provider.isHinting => ('Gợi ý: viết theo nét màu đất nung', accent),
      KanjiWritingProvider(lastVerdict: StrokeVerdict.reversed) => ('Ngược chiều — viết lại nét này theo hướng ngược lại', accent),
      KanjiWritingProvider(lastVerdict: StrokeVerdict.mismatch) =>
        ('Chưa đúng nét ${provider.done + 1} — thử lại', accent),
      _ => ('Viết nét ${provider.done + 1} / ${provider.total}', colors.textSecondary),
    };

    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w700, color: color),
      ),
    );
  }
}

/// Hai nút dưới ô viết: xin gợi ý nét kế tiếp và viết lại từ đầu.
class WritingActions extends StatelessWidget {
  const WritingActions({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiWritingProvider>();
    return Row(
      children: [
        Expanded(
          child: CozyOutlineButton(
            label: 'Gợi ý nét',
            leadingIcon: CozyIcon.eye,
            height: 48,
            onPressed: provider.isHinting ? null : provider.showHint,
          ),
        ),
        AppGap.md,
        Expanded(
          child: CozyOutlineButton(
            label: 'Viết lại',
            leadingIcon: CozyIcon.undo,
            height: 48,
            onPressed: provider.done == 0 ? null : provider.restart,
          ),
        ),
      ],
    );
  }
}

/// Viết xong cả chữ: Yuzu chúc mừng, tổng kết số lần sai và gợi ý, mời viết
/// lại hoặc lên mức khó hơn.
class WritingResult extends StatelessWidget {
  const WritingResult({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiWritingProvider>();
    final colors = context.colors;
    final next = switch (provider.mode) {
      WritingMode.trace => WritingMode.guided,
      WritingMode.guided => WritingMode.free,
      WritingMode.free => null,
    };
    final summary = provider.isPerfect
        ? 'Không sai nét nào'
        : 'Sai ${provider.totalMisses} lần · dùng ${provider.hintsUsed} gợi ý';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const YuzuMascot(size: 72, semanticLabel: 'Mèo Yuzu chúc mừng'),
            AppGap.md,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(provider.isPerfect ? 'Tuyệt vời!' : 'Hoàn thành!',
                      style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: colors.textPrimary)),
                  Text(summary, style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        AppGap.lg,
        Row(
          children: [
            Expanded(
              child: CozyOutlineButton(label: 'Viết lại', height: 48, onPressed: provider.restart),
            ),
            if (next != null) ...[
              AppGap.md,
              Expanded(
                child: CozyPrimaryButton(
                  label: next == WritingMode.guided ? 'Thử mức Gợi ý' : 'Thử Tự viết',
                  height: 48,
                  onPressed: () => provider.setMode(next),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
