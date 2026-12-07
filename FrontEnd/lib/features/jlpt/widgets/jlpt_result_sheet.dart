import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/calm_colors.dart';
import '../../../shared/widgets/xp_reward_note.dart';
import '../models/jlpt_models.dart';
import '../providers/jlpt_exam_provider.dart';

/// Bảng kết quả sau khi nộp đề, theo cách tính của kỳ thi JLPT thật: tổng trên
/// thang 180, điểm đỗ của cấp, và điểm sàn của từng phần — người ôn thi cần
/// biết "thế này đã đỗ chưa", và phần nào kéo mình xuống.
void showJlptResultSheet(BuildContext context, JLPTExamProvider provider) {
  final result = provider.result!;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => JlptResultView(
      result: result,
      onClose: () => Navigator.pop(sheetContext),
    ),
  );
}

/// Nội dung bảng kết quả; tách khỏi bottom sheet để test dựng thẳng.
class JlptResultView extends StatelessWidget {
  const JlptResultView({super.key, required this.result, required this.onClose});

  final JLPTSubmitResult result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final missing = [
      for (final part in result.parts)
        if (!part.available) part.label,
    ];
    final belowMin = result.belowMin;

    return SingleChildScrollView(
      padding: AppSpacing.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Verdict(result: result),
          if (belowMin.isNotEmpty && result.totalScore >= result.passMark) ...[
            AppGap.md,
            _Note(
              icon: Icons.info_outline,
              text: 'Tổng đã đủ điểm đỗ, nhưng ${_names(belowMin.map((part) => part.label))} '
                  'dưới điểm sàn nên vẫn tính là trượt.',
            ),
          ],
          if (!result.complete && missing.isNotEmpty) ...[
            AppGap.md,
            _Note(
              icon: Icons.headphones_outlined,
              text: 'Đề này chưa có phần ${_names(missing)}, nên điểm tính trên ${result.maxScore} '
                  'và đỗ từ ${result.passMark}. Kỳ thi thật đủ các phần, trên thang 180.',
            ),
          ],
          if (result.xp case final xp?) ...[
            AppGap.lg,
            XpRewardNote(reward: xp, subject: 'đề này'),
          ],
          AppGap.xl,
          Text('Từng phần', style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: calm.textPrimary)),
          AppGap.md,
          for (final part in result.parts) ...[
            _PartBar(part: part),
            AppGap.lg,
          ],
          Text(
            'Điểm quy đổi tỉ lệ theo số câu đúng nên chỉ để ước lượng: kỳ thi thật dùng điểm quy chuẩn.',
            style: AppTypography.ui(size: AppTypography.caption, color: calm.textSecondary),
          ),
          AppGap.xl,
          FilledButton(onPressed: onClose, child: const Text('Đóng')),
        ],
      ),
    );
  }
}

String _names(Iterable<String> labels) {
  final list = labels.toList();
  if (list.length <= 1) return list.join();
  return '${list.sublist(0, list.length - 1).join(', ')} và ${list.last}';
}

/// Đạt hay chưa, tổng điểm to, và điểm đỗ ngay dưới.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.result});

  final JLPTSubmitResult result;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final tone = result.passed ? calm.green : calm.today;
    final minima = {
      for (final part in result.parts)
        if (part.available) part.min,
    }.toList()
      ..sort();

    return Semantics(
      container: true,
      label: '${result.passed ? 'Đạt' : 'Chưa đạt'}, ${result.totalScore} trên ${result.maxScore} điểm, '
          'đỗ từ ${result.passMark}',
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(result.passed ? Icons.check_circle : Icons.flag_outlined, color: tone),
              AppGap.sm,
              Flexible(
                child: Text(
                  result.passed ? 'Đạt' : 'Chưa đạt',
                  style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w800, color: tone),
                ),
              ),
            ],
          ),
          AppGap.sm,
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '${result.totalScore}',
                style: AppTypography.ui(size: AppTypography.display + 8, weight: FontWeight.w800, color: calm.textPrimary),
              ),
              TextSpan(
                text: ' / ${result.maxScore}',
                style: AppTypography.ui(size: AppTypography.title, weight: FontWeight.w700, color: calm.textSecondary),
              ),
            ]),
            textAlign: TextAlign.center,
          ),
          AppGap.xs,
          Text(
            'Đỗ từ ${result.passMark} điểm'
            '${minima.isEmpty ? '' : ', mỗi phần từ ${minima.join(' hoặc ')} điểm'}.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: calm.card, borderRadius: AppRadius.mdAll, border: Border.all(color: calm.cardBorder)),
      child: Padding(
        padding: AppSpacing.card,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: calm.textSecondary),
            AppGap.sm,
            Expanded(
              child: Text(text, style: AppTypography.ui(size: AppTypography.bodySmall, color: calm.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Một phần: tên, điểm trên thang của phần, thanh điểm có vạch điểm sàn.
class _PartBar extends StatelessWidget {
  const _PartBar({required this.part});

  final JlptScorePart part;

  static const double _barHeight = 10;

  @override
  Widget build(BuildContext context) {
    final calm = CalmColors.of(context);
    final score = part.score;
    final below = part.available && !part.reachedMin;
    final fill = below ? calm.today : calm.green;
    final status = !part.available
        ? 'Đề không có phần này'
        : below
            ? 'Dưới điểm sàn ${part.min}'
            : 'Qua điểm sàn ${part.min}';

    return Semantics(
      container: true,
      label: part.available ? '${part.label}: $score trên ${part.max}, $status' : '${part.label}: $status',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            children: [
              Text(part.label, style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: calm.textPrimary)),
              Text(
                part.available ? '$score / ${part.max}' : '—',
                style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: calm.textPrimary),
              ),
            ],
          ),
          AppGap.xs,
          SizedBox(
            height: _barHeight,
            child: LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth;
              final ratio = part.max == 0 || score == null ? 0.0 : (score / part.max).clamp(0.0, 1.0);
              final floor = part.max == 0 ? 0.0 : part.min / part.max;
              return Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(decoration: BoxDecoration(color: calm.cardBorder, borderRadius: AppRadius.pillAll)),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: width * ratio,
                    child: DecoratedBox(decoration: BoxDecoration(color: fill, borderRadius: AppRadius.pillAll)),
                  ),
                  // Vạch điểm sàn: thanh chưa chạm vạch là phần này đang kéo cả bài xuống.
                  if (part.available)
                    Positioned(
                      left: (width * floor - 1).clamp(0.0, width - 2),
                      top: 0,
                      bottom: 0,
                      width: 2,
                      child: ColoredBox(color: calm.textPrimary),
                    ),
                ],
              );
            }),
          ),
          AppGap.xs,
          Text(
            status,
            style: AppTypography.ui(
              size: AppTypography.caption,
              weight: below ? FontWeight.w700 : FontWeight.w500,
              color: below ? context.colors.readable(calm.today) : calm.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
