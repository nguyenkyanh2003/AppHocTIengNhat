import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../vocabulary/models/vocabulary.dart';
import '../../vocabulary/providers/vocabulary_provider.dart';
import '../models/flashcard_deck.dart';
import '../models/flashcard_session.dart';
import '../widgets/flashcard_completion_card.dart';
import '../widgets/flashcard_study_controls.dart';
import '../widgets/flashcard_study_parts.dart';
import '../widgets/flashcard_widget.dart';

/// Học thẻ: lật thẻ xem nghĩa, rồi tự chấm "Chưa nhớ" (thẻ quay lại cuối phiên)
/// hay "Đã nhớ" (thẻ xong). Phiên xong khi mọi thẻ đều nhớ.
///
/// Thẻ lấy từ bộ thẻ tự tạo, từ danh sách từ vựng đang lọc, hoặc từ vựng tải
/// theo cấp độ.
class FlashcardStudyScreen extends StatefulWidget {
  final String? level;
  final List<Vocabulary>? vocabularies;
  final FlashcardDeck? flashcardDeck;

  const FlashcardStudyScreen({super.key, this.level, this.vocabularies, this.flashcardDeck});

  @override
  State<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends State<FlashcardStudyScreen> {
  FlashcardSession<FlashcardFace>? _session;
  String? _loadError;

  /// Tăng mỗi lần chấm thẻ, để thẻ mới (kể cả thẻ cũ quay lại) luôn mở ở mặt trước.
  int _step = 0;

  @override
  void initState() {
    super.initState();
    // Sau khung hình đầu: tải theo cấp độ đi qua VocabularyProvider, mà provider
    // không được báo thay đổi khi cây đang dựng.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCards();
    });
  }

  /// Bộ thẻ tự tạo, danh sách từ được truyền vào, hoặc từ vựng tải theo cấp độ.
  Future<void> _loadCards() async {
    if (_loadError != null) setState(() => _loadError = null);
    final List<FlashcardFace> cards;
    final deck = widget.flashcardDeck;
    final words = widget.vocabularies;
    if (deck != null) {
      cards = deck.cards.map(faceOfCard).toList();
    } else if (words != null) {
      cards = words.map(faceOfVocabulary).toList();
    } else {
      final provider = context.read<VocabularyProvider>();
      if (widget.level != null) {
        await provider.filterByLevel(widget.level);
      } else {
        await provider.loadVocabularies();
      }
      if (!mounted) return;
      if (provider.error case final message?) {
        setState(() => _loadError = message);
        return;
      }
      cards = provider.vocabularies.map(faceOfVocabulary).toList();
    }
    if (mounted) setState(() => _session = FlashcardSession(cards));
  }

  String get _title =>
      widget.flashcardDeck?.title ?? (widget.level != null ? 'Từ vựng ${widget.level}' : 'Học thẻ từ vựng');

  void _answer({required bool known}) {
    final session = _session;
    if (session == null || session.isFinished) return;
    setState(() {
      known ? session.markKnown() : session.markAgain();
      _step++;
    });
  }

  void _restart() => setState(() {
        _session?.restart();
        _step++;
      });

  /// ← "Chưa nhớ", → "Đã nhớ": trên desktop bàn phím là đường chấm thẻ chính.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _answer(known: false);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _answer(known: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null || session.total == 0) {
      return AppScaffold(
        title: _title,
        body: ContentWidthLimit(
          child: switch (_loadError) {
            final message? => ErrorStateView(message: message, onRetry: _loadCards),
            null => session == null ? const Center(child: CircularProgressIndicator()) : const FlashcardStudyEmpty(),
          },
        ),
      );
    }

    final card = session.current;
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: ContentWidthLimit(
          child: Focus(
            onKeyEvent: _handleKey,
            child: Column(
              children: [
                CozyTopBar(
                  title: _title,
                  leading: CozyIcon.close,
                  leadingTooltip: 'Dừng học',
                  trailing: [
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: Text(
                        card == null ? 'Xong' : '${session.position} / ${session.total}',
                        style: AppTypography.ui(
                            size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
                FlashcardStudyProgress(known: session.known, total: session.total),
                if (card == null)
                  Expanded(
                    child: FlashcardCompletionCard(
                      known: session.known,
                      againCount: session.againCount,
                      restartStudy: _restart,
                    ),
                  )
                else ...[
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppDurations.normal,
                          child: FlashcardWidget(
                            key: ValueKey(_step),
                            frontText: card.front,
                            frontSubtext: card.frontSubtext,
                            backText: card.back,
                            backSubtext: card.backSubtext,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (FlashcardSpeakButton.canSpeak(card.front)) ...[
                    FlashcardSpeakButton(
                      text: FlashcardSpeakButton.canSpeak(card.frontSubtext ?? '') ? card.frontSubtext! : card.front,
                    ),
                    AppGap.lg,
                  ],
                  FlashcardAnswerBar(
                    onAgain: () => _answer(known: false),
                    onKnown: () => _answer(known: true),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
