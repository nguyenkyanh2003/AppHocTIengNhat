import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../models/listening.dart';
import '../models/listening_topics.dart';
import 'listening_track_card.dart';

/// Hàng chip chọn chủ đề của quyển đang xem: "Tất cả" và từng chủ đề.
class ListeningTopicChips extends StatelessWidget {
  const ListeningTopicChips({super.key, required this.tracks, required this.selected, required this.onSelected});

  final List<ListeningTrack> tracks;

  /// `null` là tất cả chủ đề.
  final int? selected;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final topics = <int, String>{for (final track in tracks) track.topic: track.topicVi};

    Widget chip(int? topic, String label) => Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: ChoiceChip(
            label: Text(label),
            selected: selected == topic,
            showCheckmark: false,
            onSelected: (_) => onSelected(topic),
          ),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
      child: Row(
        children: [
          chip(null, 'Tất cả · ${tracks.length}'),
          for (final MapEntry(key: topic, value: label) in topics.entries) chip(topic, label),
        ],
      ),
    );
  }
}

/// Bài nghe gom theo chủ đề, trong chủ đề gom theo bài của giáo trình.
class ListeningTrackList extends StatelessWidget {
  const ListeningTrackList({super.key, required this.tracks, required this.onOpen, this.header});

  final List<ListeningTrack> tracks;
  final ValueChanged<ListeningTrack> onOpen;

  /// Phần cuộn cùng danh sách ở đầu (chip chủ đề).
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final topics = <int, List<ListeningTrack>>{};
    for (final track in tracks) {
      topics.putIfAbsent(track.topic, () => []).add(track);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        if (header case final header?) header,
        for (final items in topics.values)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopicHeader(track: items.first, count: items.length),
                for (final (index, track) in items.indexed) ...[
                  if (index == 0 || items[index - 1].lesson != track.lesson) _LessonLabel(track: track),
                  ListeningTrackCard(track: track, onTap: () => onOpen(track)),
                ],
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
          child: Text(kListeningSource,
              style: AppTypography.ui(size: AppTypography.caption, color: context.colors.textSecondary, height: 1.4)),
        ),
      ],
    );
  }
}

/// Đầu một chủ đề: chữ Hán đại diện, tên tiếng Việt và tên gốc.
class _TopicHeader extends StatelessWidget {
  const _TopicHeader({required this.track, required this.count});

  final ListeningTrack track;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
      child: Semantics(
        header: true,
        label: 'Chủ đề ${track.topicVi}, $count bài nghe',
        excludeSemantics: true,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.listening.withValues(alpha: colors.isDark ? 0.22 : 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(track.topicMark,
                  style: AppTypography.japaneseDisplay(
                      size: 22, weight: FontWeight.w700, color: colors.readable(AppColors.listening))),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.topicVi,
                      style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary)),
                  Text(track.topicJa, style: AppTypography.japaneseReading(color: colors.textSecondary)),
                ],
              ),
            ),
            Text('$count bài',
                style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _LessonLabel extends StatelessWidget {
  const _LessonLabel({required this.track});

  final ListeningTrack track;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Text('Bài ${track.lesson} · ${track.lessonTitleVi}',
          style: AppTypography.ui(
              size: AppTypography.bodySmall, weight: FontWeight.w700, color: context.colors.textSecondary)),
    );
  }
}
