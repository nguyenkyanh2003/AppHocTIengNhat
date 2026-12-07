import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../hanviet/providers/kanji_family_provider.dart';
import '../../hanviet/services/hanviet_service.dart';
import '../../hanviet/widgets/kanji_family_section.dart';
import '../../srs/widgets/srs_confirm_dialog.dart';
import '../models/kanji.dart';
import '../models/kanji_strokes.dart';
import '../providers/kanji_detail_provider.dart';
import '../services/kanji_service.dart';
import '../widgets/kanji_detail_header.dart';
import '../widgets/kanji_example_list.dart';
import '../widgets/kanji_readings_card.dart';
import '../widgets/kanji_review_button.dart';
import '../widgets/kanji_stroke_order_card.dart';

/// Chi tiết một chữ Kanji: Hán Việt, nghĩa, cách đọc, Cầu Hán Việt (từ cùng
/// gốc và bẫy), thứ tự nét (mở màn luyện viết), ví dụ — và nút đưa chữ vào
/// lịch ôn tập (spec Kanji SRS §3).
///
/// Provider tạo cùng màn và huỷ khi rời màn; [service] và [hanvietService] chỉ
/// để test truyền service giả.
class KanjiDetailScreen extends StatelessWidget {
  const KanjiDetailScreen({super.key, required this.kanjiId, this.service, this.hanvietService});

  final String kanjiId;
  final KanjiService? service;
  final HanvietService? hanvietService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => KanjiDetailProvider(service: service)..load(kanjiId)),
        ChangeNotifierProvider(create: (_) => KanjiFamilyProvider(service: hanvietService)..load(kanjiId)),
      ],
      child: _KanjiDetailView(kanjiId: kanjiId),
    );
  }
}

class _KanjiDetailView extends StatelessWidget {
  const _KanjiDetailView({required this.kanjiId});

  final String kanjiId;

  /// Thêm thì làm ngay; gỡ thì hỏi trước vì mất luôn tiến độ ôn của chữ.
  Future<void> _toggleReview(BuildContext context, Kanji kanji) async {
    final provider = context.read<KanjiDetailProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (kanji.isInReview &&
        !await confirmSrsAction(
          context,
          title: 'Gỡ khỏi lịch ôn?',
          message: 'Thẻ của chữ ${kanji.character} bị gỡ cùng toàn bộ tiến độ ôn của nó.',
          confirmLabel: 'Gỡ',
        )) {
      return;
    }

    final error = await provider.toggleReview();
    messenger.showSnackBar(SnackBar(
      content: Text(error ??
          (kanji.isInReview
              ? 'Đã gỡ ${kanji.character} khỏi lịch ôn.'
              : 'Đã thêm ${kanji.character} vào lịch ôn, ôn lần đầu sau 24 giờ.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KanjiDetailProvider>();

    return Scaffold(
      body: AsyncView<Kanji>(
        state: provider.detailState,
        onRetry: () => provider.load(kanjiId),
        builder: (context, kanji) {
          final strokes = KanjiStrokes.parse(kanji.strokeOrderSvg);
          return CustomScrollView(
            slivers: [
              KanjiDetailHeader(kanji: kanji),
              // `SliverAppBar` giữ nguyên bề rộng cửa sổ; chỉ nội dung đọc
              // bên dưới mới bị bó lại cho khỏi dài quá tầm mắt.
              SliverLayoutBuilder(
                builder: (context, constraints) => SliverPadding(
                  padding: ContentPane.paddingFor(
                    constraints.crossAxisExtent,
                    maxWidth: AppContentWidth.reading,
                    base: EdgeInsets.zero,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KanjiHero(
                          kanji: kanji,
                          strokes: strokes,
                          footer: KanjiReviewButton(
                            progress: kanji.srsProgress,
                            saving: provider.isSaving,
                            onPressed: () => _toggleReview(context, kanji),
                          ),
                        ),
                        if (kanji.onyomi.isNotEmpty || kanji.kunyomi.isNotEmpty) KanjiReadingsCard(kanji: kanji),
                        const KanjiFamilySection(),
                        KanjiStrokeOrderCard(
                          strokes: strokes,
                          onPractice: () => context.push('/kanji/${kanji.id}/write'),
                        ),
                        if (kanji.examples.isNotEmpty) KanjiExampleList(examples: kanji.examples),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                          child: Text(
                            'Dữ liệu Kanji: KANJIDIC2 (EDRDG) · nét chữ: KanjiVG (CC BY-SA 3.0)',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        AppGap.xl,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
