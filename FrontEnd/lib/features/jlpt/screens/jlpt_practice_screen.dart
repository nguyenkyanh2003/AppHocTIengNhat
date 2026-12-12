import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../models/jlpt_practice_question.dart';
import '../providers/jlpt_practice_provider.dart';
import '../widgets/jlpt_practice_question_card.dart';

class JLPTPracticeScreen extends StatefulWidget {
  const JLPTPracticeScreen({super.key});

  @override
  State<JLPTPracticeScreen> createState() => _JLPTPracticeScreenState();
}

class _JLPTPracticeScreenState extends State<JLPTPracticeScreen> {
  String _type = 'moji_goi';
  String? _level;

  static const _skills = {
    'moji_goi': 'Từ vựng',
    'bunpou': 'Ngữ pháp',
    'dokkai': 'Đọc',
    'choukai': 'Nghe',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => context
      .read<JLPTPracticeProvider>()
      .loadPractice(type: _type, level: _level);

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Luyện nhanh',
      actions: [
        IconButton(
          tooltip: 'Đổi bộ câu khác',
          icon: const Icon(Icons.shuffle),
          onPressed: _load,
        ),
      ],
      body: ContentWidthLimit(
        child: Column(
          children: [
            _buildFilters(),
            Expanded(
              child: Consumer<JLPTPracticeProvider>(
                builder: (context, provider, _) {
                  return AsyncView<List<JlptPracticeQuestion>>(
                    state: provider.questions,
                    onRetry: _load,
                    isEmpty: (items) => items.isEmpty,
                    emptyTitle: 'Chưa có câu hỏi',
                    emptyMessage: 'Thử chọn kỹ năng hoặc trình độ khác.',
                    emptyIcon: Icons.quiz_outlined,
                    builder: (context, items) => Column(
                      children: [
                        _ScoreBar(provider: provider, total: items.length),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: items.length,
                            itemBuilder: (context, index) =>
                                JlptPracticeQuestionCard(
                              number: index + 1,
                              question: items[index],
                              selected: provider.answerOf(index),
                              onSelect: (choice) =>
                                  provider.answer(index, choice),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: Column(
        children: [
          CozySegmentTabs<String>(
            expand: true,
            semanticLabel: 'Kỹ năng',
            options: [for (final MapEntry(:key, :value) in _skills.entries) (key, value)],
            selected: _type,
            onChanged: (value) {
              if (value == _type) return;
              setState(() => _type = value);
              _load();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          CozySegmentTabs<String?>(
            expand: true,
            semanticLabel: 'Trình độ',
            options: [for (final level in const [null, 'N5', 'N4', 'N3', 'N2', 'N1']) (level, level ?? 'Tất cả')],
            selected: _level,
            onChanged: (value) {
              if (value == _level) return;
              setState(() => _level = value);
              _load();
            },
          ),
        ],
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.provider, required this.total});

  final JLPTPracticeProvider provider;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đã làm ${provider.answeredCount}/$total câu',
                  style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w700, color: colors.textSecondary),
                ),
              ),
              Text(
                'Đúng ${provider.correctCount}',
                style: AppTypography.ui(size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.primaryStrong),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (total <= 30)
            SegmentBar(total: total, done: provider.answeredCount)
          else
            SoftProgressBar(value: total == 0 ? 0 : provider.answeredCount / total, fill: colors.primary),
        ],
      ),
    );
  }
}
