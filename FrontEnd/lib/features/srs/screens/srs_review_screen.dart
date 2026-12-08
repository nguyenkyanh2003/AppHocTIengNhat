import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/srs_card.dart';
import '../providers/srs_provider.dart';
import '../widgets/srs_card_menu.dart';
import '../widgets/srs_confirm_dialog.dart';
import '../widgets/srs_review_pane.dart';
import '../widgets/srs_session_summary.dart';
import '../widgets/srs_type_filter.dart';
import '../widgets/srs_undo_button.dart';

/// Ôn tập hôm nay: từng thẻ đến hạn (từ vựng và Kanji, lọc được theo loại),
/// tự nhớ → lật → "Nhớ"/"Chưa nhớ".
///
/// Tải đợt đầu dùng [AsyncView]; lỗi của một thao tác trên thẻ hiện ngay dưới
/// thẻ kèm nút thử lại, không thay cả phiên bằng màn lỗi và làm mất thẻ đang ôn.
///
/// Bàn phím là đường chấm thẻ thứ hai: phím cách lật thẻ, ← "Chưa nhớ",
/// → "Nhớ" — cùng quy ước với màn học bộ thẻ, nên người học không phải nhớ hai
/// bộ phím cho cùng một việc.
class SrsReviewScreen extends StatefulWidget {
  const SrsReviewScreen({super.key});

  @override
  State<SrsReviewScreen> createState() => _SrsReviewScreenState();
}

class _SrsReviewScreenState extends State<SrsReviewScreen> {
  /// Đổi sau mỗi lượt chấm để nhãn xác nhận chạy lại; 0 là chưa chấm thẻ nào.
  int _gradeToken = 0;
  bool _lastRemembered = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SrsProvider>().startSession();
    });
  }

  /// Chạy một thao tác rồi báo thông điệp một lần của provider (thẻ vừa đổi ở
  /// nơi khác...). Phiên vừa kết thúc thì làm mới chuỗi ngày và XP.
  Future<void> _run(Future<void> Function(SrsProvider provider) action) async {
    final provider = context.read<SrsProvider>();
    final streak = context.read<StreakProvider>();
    final messenger = ScaffoldMessenger.of(context);

    await action(provider);

    final notice = provider.consumeNotice();
    if (notice != null) messenger.showSnackBar(SnackBar(content: Text(notice)));
    // Lượt cuối có thể còn chờ hoàn tác: XP chỉ có sau khi nó được gửi.
    if (provider.isFinished) provider.whenSaved().then((_) => streak.loadStreak());
  }

  /// Chấm một lượt. Nhãn xác nhận chỉ chạy khi lượt đã được ghi, để người học
  /// không thấy "Nhớ" cho một lượt vừa lỗi mạng.
  Future<void> _answer(bool remembered) async {
    await _run((provider) => provider.answer(remembered: remembered));
    if (!mounted || context.read<SrsProvider>().actionError != null) return;
    setState(() {
      _lastRemembered = remembered;
      _gradeToken++;
    });
  }

  Future<void> _remove() async {
    final confirmed = await confirmSrsAction(
      context,
      title: 'Xoá khỏi lịch ôn?',
      message: 'Thẻ bị gỡ khỏi lịch ôn cùng toàn bộ tiến độ ôn của nó.',
      confirmLabel: 'Xoá',
    );
    if (confirmed && mounted) {
      await _run((provider) => provider.removeCurrent());
    }
  }

  /// Phím cách lật thẻ, ← / → chấm lượt. Không nhận phím khi đang gửi hoặc khi
  /// thẻ mất nội dung — hai trường hợp đó không có lượt nào để chấm.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final provider = context.read<SrsProvider>();
    final keyboard = HardwareKeyboard.instance;
    if (event.logicalKey == LogicalKeyboardKey.keyZ && (keyboard.isControlPressed || keyboard.isMetaPressed)) {
      if (!provider.canUndo) return KeyEventResult.ignored;
      provider.undo();
      return KeyEventResult.handled;
    }
    final card = provider.currentCard;
    if (card == null || provider.isBusy || card.unavailable) {
      return KeyEventResult.ignored;
    }

    if (!provider.isRevealed) {
      if (event.logicalKey != LogicalKeyboardKey.space) {
        return KeyEventResult.ignored;
      }
      provider.reveal();
      return KeyEventResult.handled;
    }

    final remembered = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => true,
      LogicalKeyboardKey.arrowLeft => false,
      _ => null,
    };
    if (remembered == null) return KeyEventResult.ignored;
    _answer(remembered);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SrsProvider>();
    final card = provider.currentCard;
    final undo = switch (provider.pendingRemembered) {
      final remembered? when provider.canUndo => SrsUndoButton(remembered: remembered, onUndo: provider.undo),
      _ => null,
    };

    return AppScaffold(
      title: 'Ôn tập hôm nay',
      chromeless: true,
      body: Focus(
        autofocus: true,
        onKeyEvent: _handleKey,
        child: Column(
          children: [
            ContentWidthLimit(
              child: CozyTopBar(
                title: 'Ôn tập hôm nay',
                leading: CozyIcon.close,
                leadingTooltip: 'Dừng ôn',
                trailing: [
                  if (card != null)
                    SrsCardMenu(
                      enabled: !provider.isBusy,
                      onSkip: () => _run((provider) => provider.skip()),
                      onReset: () => _run((provider) => provider.resetCurrent()),
                      onRemove: () => _run((provider) => provider.removeCurrent()),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: SrsTypeFilter(
                selected: provider.typeFilter,
                enabled: !provider.isBusy,
                onChanged: provider.setTypeFilter,
              ),
            ),
            Expanded(
              child: AsyncView<List<SrsCard>>(
                state: provider.sessionState,
                onRetry: provider.reloadBatch,
                builder: (context, cards) => cards.isEmpty
                    ? SingleChildScrollView(
                        child: ContentPane(
                          child: SrsSessionSummary(
                            tally: provider.tally,
                            stats: provider.statsState,
                            onRestart: provider.startSession,
                            onDone: () => context.go('/review'),
                            undo: undo,
                          ),
                        ),
                      )
                    : SrsReviewPane(
                        card: cards.first,
                        queued: cards.length,
                        handled: provider.handledCount,
                        due: provider.dueCount,
                        revealed: provider.isRevealed,
                        busy: provider.isBusy,
                        actionError: provider.actionError,
                        gradeToken: _gradeToken,
                        lastRemembered: _lastRemembered,
                        onReveal: provider.reveal,
                        onAnswer: _answer,
                        onSkip: () => _run((provider) => provider.skip()),
                        onRemove: _remove,
                        onRetryAction: () =>
                            _run((provider) => provider.retry()),
                        undo: undo,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
