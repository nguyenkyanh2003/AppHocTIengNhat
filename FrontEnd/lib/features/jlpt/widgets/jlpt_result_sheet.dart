import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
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
    backgroundColor: context.colors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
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
    final missing = [
      for (final part in result.parts)
        if (!part.available) part.label,
    ];
    final belowMin = result.belowMin;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.lg, 20, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Verdict(result: result),
          if (belowMin.isNotEmpty && result.totalScore >= result.passMark) ...[
            const SizedBox(height: AppSpacing.md),
            _Note(
              icon: Icons.info_outline,
              text: 'Tổng đã đủ điểm đỗ, nhưng ${_names(belowMin.map((part) => part.label))} '
                  'dưới điểm sàn nên vẫn tính là trượt.',
            ),
          ],
          if (!result.complete && missing.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _Note(
              icon: Icons.headphones_outlined,
              text: 'Đề này chưa có phần ${_names(missing)}, nên điểm tính trên ${result.maxScore} '
                  'và đỗ từ ${result.passMark}. Kỳ thi thật đủ các phần, trên thang 180.',
            ),
          ],
          if (result.xp case final xp?) ...[
            const SizedBox(height: AppSpacing.lg),
            XpRewardNote(reward: xp, subject: 'đề này'),
          ],
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Từng phần'),
          const SizedBox(height: 10),
          CozyPanel(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 18, AppSpacing.lg, AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final part in result.parts) ...[
                  _PartBar(part: part),
                  const SizedBox(height: 18),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Điểm quy đổi tỉ lệ theo số câu đúng nên chỉ để ước lượng: kỳ thi thật dùng điểm quy chuẩn.',
            style: AppTypography.ui(size: AppTypography.caption, color: context.colors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: AppSpacing.xl),
          CozyPrimaryButton(label: 'Đóng', height: 56, onPressed: onClose),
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

/// Đạt hay chưa: điểm tổng thật to, con dấu 合 khi đỗ, điểm đỗ ngay dưới.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.result});

  final JLPTSubmitResult result;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = colors.readable(result.passed ? colors.ok : colors.clay);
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
          const SectionLabel('Kết quả thi thử'),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: '${result.totalScore}',
                        style:
                            AppTypography.ui(size: 56, weight: FontWeight.w900, color: colors.textPrimary, height: 1),
                      ),
                      TextSpan(
                        text: ' / ${result.maxScore}',
                        style: AppTypography.ui(
                            size: AppTypography.title, weight: FontWeight.w700, color: colors.textSecondary),
                      ),
                    ]),
                  ),
                ),
              ),
              if (result.passed) ...[
                const SizedBox(width: AppSpacing.lg),
                const HankoStamp('合', size: 56),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: tone, width: 1.5),
            ),
            child: Text(
              result.passed ? 'Đạt' : 'Chưa đạt',
              style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: tone),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Đỗ từ ${result.passMark} điểm'
            '${minima.isEmpty ? '' : ', mỗi phần từ ${minima.join(' hoặc ')} điểm'}.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.4),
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
    final colors = context.colors;
    return CozyPanel(
      radius: 16,
      padding: const EdgeInsets.all(14),
      color: colors.surfaceVariant,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.45)),
          ),
        ],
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
    final colors = context.colors;
    final score = part.score;
    final below = part.available && !part.reachedMin;
    final fill = below ? colors.clay : AppColors.progress;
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
              Text(part.label, style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.textPrimary)),
              Text(
                part.available ? '$score / ${part.max}' : '—',
                style: AppTypography.ui(size: 15, weight: FontWeight.w800, color: colors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: _barHeight,
            child: LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth;
              final ratio = part.max == 0 || score == null ? 0.0 : (score / part.max).clamp(0.0, 1.0);
              final floor = part.max == 0 ? 0.0 : part.min / part.max;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(color: colors.surfaceVariant, borderRadius: AppRadius.pillAll)),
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
                      top: -2,
                      bottom: -2,
                      width: 2,
                      child: ColoredBox(color: colors.textPrimary),
                    ),
                ],
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(
            status,
            style: AppTypography.ui(
              size: AppTypography.caption,
              weight: below ? FontWeight.w800 : FontWeight.w500,
              color: below ? colors.readable(colors.clay) : colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
