import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_quiz.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/listening.dart';
import '../models/listening_topics.dart';
import '../providers/listening_provider.dart';
import '../providers/listening_session_provider.dart';
import '../services/listening_service.dart';
import '../widgets/listening_audio.dart';
import '../widgets/listening_prepare_view.dart';
import '../widgets/listening_question_view.dart';
import '../widgets/listening_result_view.dart';

/// Một lượt nghe: chuẩn bị từ vựng → nghe và trả lời → kết quả kèm lời thoại.
/// [service] chỉ để test truyền dữ liệu giả.
class ListeningSessionScreen extends StatefulWidget {
  const ListeningSessionScreen({super.key, required this.trackId, this.service});

  final String trackId;
  final ListeningService? service;

  @override
  State<ListeningSessionScreen> createState() => _ListeningSessionScreenState();
}

class _ListeningSessionScreenState extends State<ListeningSessionScreen> {
  late final _session = ListeningSessionProvider(service: widget.service)..start(widget.trackId);

  /// Một trình phát cho cả lượt; mỗi đoạn mở ở lần bấm nghe đầu tiên.
  final _audio = ListeningAudio();

  @override
  void dispose() {
    _audio.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(value: _session, child: _buildSession(context));

  Widget _buildSession(BuildContext context) {
    return Consumer<ListeningSessionProvider>(
      builder: (context, session, _) {
        final loaded = session.session.valueOrNull;
        final asking = session.phase == ListeningPhase.questions;
        final title = loaded?.track.titleVi ?? 'Luyện nghe';

        return PopScope(
          // Back của Android và trình duyệt đi qua cùng cửa với nút rời phiên.
          canPop: !asking || session.answers.isEmpty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave();
          },
          child: QuizScaffold(
            header: asking
                ? QuizHeader(
                    title: title,
                    index: session.index,
                    total: session.total,
                    onClose: _leave,
                    onJump: session.goTo,
                    closeTooltip: 'Rời bài nghe',
                    status: 'Đã trả lời ${session.answers.length} / ${session.total}',
                    answered: session.answered,
                    pill: loaded == null ? null : listeningBook(loaded.track.book).nameVi,
                  )
                : ContentWidthLimit(
                    child: CozyTopBar(
                      title: session.phase == ListeningPhase.result ? 'Kết quả' : 'Luyện nghe',
                      leading: CozyIcon.close,
                      leadingTooltip: 'Rời bài nghe',
                      onLeading: _leave,
                    ),
                  ),
            body: AsyncView<ListeningSession>(
              state: session.session,
              onRetry: () => session.start(widget.trackId),
              builder: (context, loaded) => QuizBody(children: [_phaseView(session, loaded)]),
            ),
            bottom: switch ((session.phase, loaded)) {
              (ListeningPhase.prepare, final _?) => QuizNextBar(label: 'Bắt đầu nghe', onPressed: _begin),
              (ListeningPhase.questions, _) => ListeningQuestionBar(
                  isFirst: session.index == 0,
                  isLast: session.isLast,
                  isSubmitting: session.isSubmitting,
                  onPrevious: session.previous,
                  onNext: session.next,
                  onSubmit: _submit,
                ),
              _ => null,
            },
          ),
        );
      },
    );
  }

  Widget _phaseView(ListeningSessionProvider session, ListeningSession loaded) {
    final audio = _audio;
    return switch (session.phase) {
      ListeningPhase.prepare => ListeningPrepareView(session: loaded),
      ListeningPhase.questions => ListeningQuestionView(
          key: ValueKey(session.index),
          question: session.current!,
          clip: loaded.clipAt(session.current!.clip),
          audio: audio,
          picked: session.picked,
          onPick: session.pick,
        ),
      ListeningPhase.result => ListeningResultView(
          session: loaded,
          result: session.result!,
          audio: audio,
          onAgain: _again,
          onDone: _done,
        ),
    };
  }

  void _begin() {
    _audio.stop();
    _session.begin();
  }

  Future<void> _submit() async {
    final unanswered = _session.total - _session.answers.length;
    if (unanswered > 0 && _session.answers.isNotEmpty && !await _confirm(
          title: 'Nộp bài khi còn $unanswered câu bỏ trống?',
          message: 'Câu bỏ trống tính là sai.',
          stay: 'Làm tiếp',
          go: 'Nộp bài',
        )) {
      return;
    }
    await _audio.stop();
    final error = await _session.submit();
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.errorStrong));
      return;
    }
    // XP, chuỗi ngày và điểm cao nhất trong danh sách cập nhật ngay.
    context.read<StreakProvider>().loadStreak();
    final book = _session.session.valueOrNull?.track.book;
    if (book != null) context.read<ListeningProvider>().load(book, force: true);
  }

  void _again() {
    _audio.stop();
    _session.start(widget.trackId);
  }

  void _done() => context.canPop() ? context.pop() : context.go('/listening');

  /// Rời bài khi đang làm dở thì hỏi lại: bài làm chỉ nằm trong màn này.
  Future<void> _leave() async {
    final answered = _session.answers.length;
    if (_session.phase == ListeningPhase.questions && answered > 0 && !await _confirm(
          title: 'Rời bài nghe?',
          message: '$answered câu đã trả lời sẽ không được lưu.',
          stay: 'Nghe tiếp',
          go: 'Rời bài',
        )) {
      return;
    }
    if (!mounted) return;
    await _audio.stop();
    if (mounted) _done();
  }

  Future<bool> _confirm({required String title, required String message, required String stay, required String go}) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(stay)),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(go)),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
