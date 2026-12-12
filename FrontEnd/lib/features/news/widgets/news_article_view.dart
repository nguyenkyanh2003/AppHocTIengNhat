import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../models/news.dart';
import '../models/news_reading.dart';
import 'news_reader_body.dart';
import 'reading_text.dart';
import 'related_news_list.dart';

/// Một bài đọc, dàn như trang giấy đọc chậm: thanh trên mảnh (quay lại, cỡ
/// chữ, lưu bài), vạch sage cho biết đã đọc tới đâu, rồi cấp độ, tiêu đề, dòng
/// ghi rõ bài do AI soạn, ảnh minh hoạ, nội dung (chạm để tra khi có bản đọc)
/// và tin liên quan cuối bài.
class NewsArticleView extends StatefulWidget {
  const NewsArticleView({
    super.key,
    required this.news,
    required this.related,
    required this.bookmarked,
    required this.onToggleBookmark,
    required this.onOpenRelated,
    required this.reading,
    required this.actions,
  });

  final News news;
  final List<News> related;
  final bool bookmarked;
  final VoidCallback onToggleBookmark;
  final ValueChanged<News> onOpenRelated;
  final ViewState<NewsReading> reading;
  final ReaderActions actions;

  @override
  State<NewsArticleView> createState() => _NewsArticleViewState();
}

class _NewsArticleViewState extends State<NewsArticleView> {
  final _scroll = ScrollController();

  /// Phần bài đã cuộn qua (0–1), cho vạch tiến độ dưới thanh trên.
  final _progress = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_track);
  }

  void _track() {
    final position = _scroll.position;
    _progress.value = position.maxScrollExtent <= 0 ? 1 : (position.pixels / position.maxScrollExtent).clamp(0, 1);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _toggleBookmark() {
    // `bookmarked` là trạng thái trước khi bấm.
    final wasBookmarked = widget.bookmarked;
    widget.onToggleBookmark();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(wasBookmarked ? 'Đã bỏ lưu tin tức' : 'Đã lưu tin tức'),
      duration: const Duration(seconds: 1),
    ));
  }

  /// Tiêu đề cũng chạm để tra được khi bản đọc đã có.
  Widget _title(BuildContext context) {
    final style = readerStyle(context, headingLevel: 0, scale: widget.actions.fontScale);
    final segments = widget.reading.valueOrNull?.title ?? const <ReadingSegment>[];
    if (segments.isEmpty) return Text(widget.news.title, style: style.copyWith(height: 1.5));
    return ReadingText(
      segments: segments,
      style: style,
      furigana: widget.actions.furigana,
      onLookup: widget.actions.onLookup,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final news = widget.news;
    return Column(
      children: [
        ContentWidthLimit(
          child: CozyTopBar(
            trailing: [
              if (widget.actions.onCycleFontSize case final cycle?)
                Tooltip(
                  message: 'Đổi cỡ chữ',
                  child: TextButton(
                    onPressed: cycle,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      foregroundColor: colors.textPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        const TextSpan(text: 'A'),
                        TextSpan(text: ' a', style: AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800)),
                      ]),
                      style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                    ),
                  ),
                ),
              CozyIconButton(
                icon: CozyIcon.bookmark,
                tooltip: widget.bookmarked ? 'Bỏ lưu tin' : 'Lưu tin',
                color: widget.bookmarked ? colors.readable(colors.clay) : colors.textPrimary,
                onPressed: _toggleBookmark,
              ),
            ],
          ),
        ),
        ContentWidthLimit(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: ValueListenableBuilder<double>(
              valueListenable: _progress,
              builder: (context, value, _) => SoftProgressBar(
                value: value,
                height: 2,
                fill: AppColors.progress,
                semanticLabel: 'Đã đọc ${(value * 100).round()}% bài',
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            child: ContentPane(
              maxWidth: AppContentWidth.reading,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NewsMeta(news: news),
                  const SizedBox(height: 10),
                  _title(context),
                  const SizedBox(height: 10),
                  const _AiDisclosure(),
                  if (news.imageUrl case final url?) ...[
                    const SizedBox(height: 14),
                    _IllustrationImage(url: url),
                  ],
                  const SizedBox(height: 18),
                  NewsArticleBody(html: news.contentHtml, reading: widget.reading, actions: widget.actions),
                  if (widget.related.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const DashedRule(),
                    const SizedBox(height: 20),
                    Text('Tin tức liên quan',
                        style: AppTypography.ui(
                            size: AppTypography.subtitle, weight: FontWeight.w800, color: colors.textPrimary)),
                    const SizedBox(height: 12),
                    RelatedNewsList(items: widget.related, onOpen: widget.onOpenRelated),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Cấp độ và ngày đăng của bài.
class _NewsMeta extends StatelessWidget {
  const _NewsMeta({required this.news});

  final News news;

  @override
  Widget build(BuildContext context) {
    final muted = AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w700, color: context.colors.textSecondary);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (news.level != null) SoftPill(news.level!),
        Text(news.timeAgo, style: muted),
      ],
    );
  }
}

/// Nói thẳng bài này là gì trước khi người học đọc: bài luyện đọc do AI soạn,
/// không phải tin thời sự, và ảnh cũng do AI tạo.
class _AiDisclosure extends StatelessWidget {
  const _AiDisclosure();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: LineIcon(CozyIcon.info, size: 16, color: colors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Bài luyện đọc do AI soạn, không phải tin thời sự. Ảnh minh hoạ cũng do AI tạo.',
            style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary, height: 1.5),
          ),
        ),
      ],
    );
  }
}

/// Ảnh minh hoạ cỡ lớn, giải mã đúng bề rộng đang hiện (ảnh gốc rộng gần 3000
/// điểm ảnh).
class _IllustrationImage extends StatelessWidget {
  const _IllustrationImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      image: true,
      label: 'Ảnh minh hoạ do AI tạo',
      child: ClipRRect(
        borderRadius: AppRadius.lgAll,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: LayoutBuilder(
            builder: (context, constraints) => Image.network(
              url,
              fit: BoxFit.cover,
              cacheWidth: (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
              errorBuilder: (context, error, stackTrace) => ColoredBox(color: colors.surfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
