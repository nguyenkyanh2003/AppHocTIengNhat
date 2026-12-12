import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/notebook.dart';
import '../../../shared/widgets/cozy_marks.dart';
import 'notebook_type_badge.dart';

/// Một ghi chú trong danh sách; chạm để mở chi tiết.
class NotebookNoteCard extends StatelessWidget {
  const NotebookNoteCard({super.key, required this.note});

  final Notebook note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CozyPanel(
        onTap: () => context.push('/notebook/${note.id}'),
        radius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  NotebookTypeBadge(type: note.type),
                  Text(
                    _relativeDate(note.updatedAt),
                    style: AppTypography.ui(size: AppTypography.caption, color: context.colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              note.title,
              style: AppTypography.ui(
                  size: AppTypography.body, weight: FontWeight.w800, color: context.colors.textPrimary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              note.content,
              style: AppTypography.ui(size: AppTypography.bodySmall, color: context.colors.textSecondary, height: 1.5),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (note.tags.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [for (final tag in note.tags.take(3)) SoftPill('#$tag', outlined: true)],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _relativeDate(DateTime date) {
    final days = DateTime.now().difference(date).inDays;
    return switch (days) {
      0 => 'Hôm nay',
      1 => 'Hôm qua',
      < 7 => '$days ngày trước',
      _ => '${date.day}/${date.month}/${date.year}',
    };
  }
}
