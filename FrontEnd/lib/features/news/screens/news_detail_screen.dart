import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/news_provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../models/news.dart';
import '../models/news_reading.dart';
import '../widgets/news_article_view.dart';
import '../widgets/news_reader_body.dart';
import '../widgets/word_lookup_sheet.dart';

class NewsDetailScreen extends StatefulWidget {
  final String newsId;

  const NewsDetailScreen({Key? key, required this.newsId}) : super(key: key);

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  /// Cỡ chữ bài đọc: nhỏ / vừa / lớn (18 · 20 · 23 so với chữ thường 18).
  static const _fontScales = [1.0, 1.12, 1.28];
  int _fontStep = 0;
  @override
  void initState() {
    super.initState();
    _loadAfterFrame();
  }

  /// Cùng route chỉ đổi mã (sửa địa chỉ trên web) thì màn được dùng lại,
  /// `initState` không chạy lần nữa: phải tự tải bài mới.
  @override
  void didUpdateWidget(covariant NewsDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.newsId != widget.newsId) _loadAfterFrame();
  }

  /// Sau khung hình: đang dựng cây thì provider chưa được phép báo thay đổi.
  void _loadAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => context.read<NewsProvider>().loadDetail(widget.newsId);

  /// Bài đang đọc là state dùng chung, nên quay về từ một tin liên quan phải
  /// tải lại bài của màn này.
  Future<void> _openRelated(News news) async {
    await context.push('/news/${news.id}');
    if (mounted) await _load();
  }

  Future<void> _lookup(ReadingSegment segment) {
    final provider = context.read<NewsProvider>();
    final word = segment.word;
    return showWordLookup(
      context,
      segment: segment,
      inReview: word != null && provider.isInReview(word.id),
      onAddToReview: provider.addToReview,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NewsProvider>();
    // Đang tải hay lỗi thì cần thanh trên riêng để còn nút quay lại; có bài
    // thì bài tự dựng thanh trên của nó (cỡ chữ, lưu bài).
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            if (!provider.detailState.hasData)
              const ContentWidthLimit(child: CozyTopBar(title: 'Chi tiết tin tức')),
            Expanded(
              child: AsyncView<News>(
                state: provider.detailState,
                onRetry: _load,
                builder: (context, news) => NewsArticleView(
                  news: news,
                  related: provider.related,
                  bookmarked: provider.isBookmarked(news.id),
                  onToggleBookmark: () => provider.toggleBookmark(news.id),
                  onOpenRelated: _openRelated,
                  reading: provider.readingState,
                  actions: ReaderActions(
                    furigana: provider.furigana,
                    onToggleFurigana: provider.toggleFurigana,
                    onLookup: _lookup,
                    onRetry: provider.retryReading,
                    fontScale: _fontScales[_fontStep],
                    onCycleFontSize: () => setState(() => _fontStep = (_fontStep + 1) % _fontScales.length),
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
