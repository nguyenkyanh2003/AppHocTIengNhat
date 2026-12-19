import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/level_badge.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../models/jlpt_models.dart';
import '../providers/jlpt_provider.dart';

class JLPTListScreen extends StatefulWidget {
  const JLPTListScreen({super.key});

  @override
  State<JLPTListScreen> createState() => _JLPTListScreenState();
}

class _JLPTListScreenState extends State<JLPTListScreen> {
  static const _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<JLPTProvider>().loadExams();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JLPTProvider>();
    return AppScaffold(
      title: 'Luyện thi JLPT',
      actions: [
        IconButton(
          tooltip: 'Luyện nhanh',
          icon: const Icon(Icons.play_circle_outline),
          onPressed: () => context.push('/jlpt-practice'),
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xs),
              child: CozySegmentTabs<String?>(
                expand: true,
                semanticLabel: 'Trình độ',
                options: [(null, 'Tất cả'), for (final level in _levels) (level, level)],
                selected: provider.level,
                onChanged: (level) => provider.loadExams(level: level),
              ),
            ),
            Expanded(
              child: AsyncView<List<JLPTExamBrief>>(
                state: provider.exams,
                onRetry: provider.reload,
                isEmpty: (exams) => exams.isEmpty,
                emptyTitle: 'Chưa có đề thi nào',
                emptyMessage: 'Thử chọn trình độ khác.',
                emptyIcon: Icons.assignment_outlined,
                builder: (context, exams) => RefreshIndicator(
                  onRefresh: provider.reload,
                  child: PagedListView<JLPTExamBrief>(
                    items: exams,
                    padding: AppSpacing.page,
                    hasMore: provider.hasMore,
                    isLoadingMore: provider.isLoadingMore,
                    loadMoreError: provider.loadMoreError,
                    onLoadMore: provider.loadMore,
                    itemBuilder: (context, exam) => _ExamCard(exam: exam),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.exam});

  final JLPTExamBrief exam;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final description = exam.description;
    final last = exam.lastResult;
    final meta = AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w600, color: colors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        radius: 18,
        onTap: () => context.push(Uri(path: '/jlpt/${exam.id}/exam', queryParameters: {'title': exam.title}).toString()),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exam.title,
                    style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(size: AppTypography.bodySmall - 1, color: colors.textSecondary, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      LevelBadge(exam.level, compact: true),
                      Text('Thời gian: ${exam.timeLimit} phút · Số câu: ${exam.totalQuestions}', style: meta),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (exam.scoreScale case final scale?)
                    Text(
                      scale.complete
                          ? 'Đỗ từ ${scale.passMark}/${scale.max} điểm'
                          : 'Đỗ từ ${scale.passMark}/${scale.max} điểm · chưa có phần ${scale.missing.join(', ')}',
                      style: meta,
                    ),
                  if (last != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SoftPill(last.isPassed ? 'Đạt' : 'Chưa đạt', outlined: !last.isPassed),
                        // Bài làm trước khi có thang điểm 180 không có điểm tối đa: chỉ ghi số điểm.
                        Text(
                          'Lần gần nhất: '
                          '${last.maxScore == null ? '${last.score} điểm' : '${last.score}/${last.maxScore}'}',
                          style: meta,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            LineIcon(CozyIcon.chevronRight, size: 18, color: colors.textDisabled),
          ],
        ),
      ),
    );
  }
}
