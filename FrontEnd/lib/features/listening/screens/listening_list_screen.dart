import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../models/listening.dart';
import '../models/listening_topics.dart';
import '../providers/listening_provider.dart';
import '../widgets/listening_track_list.dart';

/// Luyện nghe theo giáo trình いろどり: chọn quyển, rồi chủ đề đời sống; mỗi
/// bài nghe là một tình huống gồm vài đoạn ngắn, kèm một lượt câu hỏi.
class ListeningListScreen extends StatefulWidget {
  const ListeningListScreen({super.key});

  @override
  State<ListeningListScreen> createState() => _ListeningListScreenState();
}

class _ListeningListScreenState extends State<ListeningListScreen> {
  String _book = kListeningBooks.first.code;
  int? _topic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load({bool force = false}) => context.read<ListeningProvider>().load(_book, force: force);

  void _selectBook(String book) {
    setState(() {
      _book = book;
      _topic = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = context.watch<ListeningProvider>().tracksOf(_book);
    final book = listeningBook(_book);

    return AppScaffold(
      title: 'Luyện nghe',
      onRefresh: () => _load(force: true),
      body: ContentWidthLimit(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Hội thoại đời sống ở Nhật theo chủ đề. Câu hỏi đổi theo từng đoạn: '
                    'nghe số, ai nói, câu đáp, từ còn thiếu…',
                    style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CozySegmentTabs<String>(
                    expand: true,
                    semanticLabel: 'Chọn quyển',
                    options: [for (final book in kListeningBooks) (book.code, book.nameVi)],
                    selected: _book,
                    onChanged: _selectBook,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text('${book.nameJa} · ${book.level}',
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: colors.textSecondary)),
                ],
              ),
            ),
            Expanded(
              child: AsyncView<List<ListeningTrack>>(
                state: state,
                onRetry: () => _load(force: true),
                isEmpty: (tracks) => tracks.isEmpty,
                emptyTitle: 'Chưa có bài nghe ${book.nameVi}',
                emptyMessage: 'Kho bài nghe lấy từ giáo trình いろどり. Quyển này chưa được nạp lời thoại.',
                emptyIcon: Icons.headphones_outlined,
                builder: (context, tracks) => RefreshIndicator(
                  onRefresh: () => _load(force: true),
                  child: ListeningTrackList(
                    tracks: [for (final track in tracks) if (_topic == null || track.topic == _topic) track],
                    onOpen: (track) => context.push('/listening/${track.id}'),
                    header: ListeningTopicChips(
                      tracks: tracks,
                      selected: _topic,
                      onSelected: (topic) => setState(() => _topic = topic),
                    ),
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
