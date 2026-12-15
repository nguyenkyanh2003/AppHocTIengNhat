import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../streaks/providers/streak_provider.dart';
import '../models/jlpt_models.dart';
import '../providers/jlpt_exam_provider.dart';
import '../widgets/jlpt_audio_bar.dart';
import '../widgets/jlpt_exam_audio.dart';
import '../widgets/jlpt_exam_bottom_bar.dart';
import '../widgets/jlpt_exam_dialogs.dart';
import '../widgets/jlpt_exam_sections.dart';
import '../widgets/jlpt_result_sheet.dart';

/// Phòng thi: một đề đầy đủ bốn phần, đồng hồ đếm ngược, bảng số câu và nộp bài.
///
/// Chiếm trọn màn hình, lối ra duy nhất là nút đóng (hoặc Back) — có bài làm dở
/// thì hỏi lại. Bài làm được lưu nháp nên rời đi rồi mở lại đề là làm tiếp.
class JLPTExamScreen extends StatefulWidget {
  final String examId;
  final String title;
  const JLPTExamScreen({super.key, required this.examId, required this.title});

  @override
  State<JLPTExamScreen> createState() => _JLPTExamScreenState();
}

class _JLPTExamScreenState extends State<JLPTExamScreen> {
  late final JLPTExamProvider _exam = context.read<JLPTExamProvider>();
  final _audio = JlptExamAudio();
  final Map<String, GlobalKey> _questionKeys = {};
  bool _autoSubmitted = false;

  @override
  void initState() {
    super.initState();
    _exam.addListener(_onExamChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadExam();
    });
  }

  @override
  void dispose() {
    _exam.removeListener(_onExamChanged);
    // Rời màn theo đường nào cũng dừng đồng hồ và ghi nháp.
    unawaited(_exam.pause(examId: widget.examId));
    _audio.dispose();
    super.dispose();
  }

  Future<void> _loadExam() async {
    _autoSubmitted = false;
    await _exam.loadExam(widget.examId);
    if (!mounted || !_exam.examOf(widget.examId).hasData || _exam.timeUp) return;
    final restored = _exam.takeRestoredCount();
    if (restored == 0) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Đã mở lại bài làm dở: $restored câu đã chọn.'),
      action: SnackBarAction(
        label: 'Làm lại từ đầu',
        onPressed: () {
          if (mounted && _exam.examOf(widget.examId).hasData) _exam.restart();
        },
      ),
    ));
  }

  /// Hết giờ thì thu bài như phòng thi thật — một lần, và chỉ khi đã có câu để chấm.
  void _onExamChanged() {
    if (!_exam.timeUp || _autoSubmitted || _exam.answeredCount == 0 || _exam.isSubmitting) return;
    if (!_exam.examOf(widget.examId).hasData) return;
    _autoSubmitted = true;
    _submit(askFirst: false);
  }

  Future<void> _submit({bool askFirst = true}) async {
    final total = _exam.examOf(widget.examId).valueOrNull?.answerKeys.length ?? 0;
    final answered = _exam.answeredCount;
    if (askFirst && !_exam.timeUp && answered > 0 && answered < total &&
        !await confirmSubmitJlptExam(context, answered: answered, total: total)) {
      return;
    }
    if (!mounted || !_exam.examOf(widget.examId).hasData || _exam.isSubmitting || _exam.hasSubmitted) return;
    final error = await _exam.submit();
    if (!mounted || !_exam.examOf(widget.examId).hasData) return;
    if (error == null) {
      if (!_exam.hasSubmitted) return;
      // XP và chuỗi ngày trên trang chủ, hồ sơ cập nhật ngay, không chờ mở lại app.
      context.read<StreakProvider>().loadStreak();
      showJlptResultSheet(context, _exam);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.errorStrong));
    }
  }

  /// Mở thẳng đường dẫn đề thi (dán link, tải lại trang web) thì không có gì để
  /// pop, nên lùi về danh sách đề chứ không để nút đóng chết.
  Future<void> _leave() async {
    if (_exam.hasUnsavedWork && !await confirmLeaveJlptExam(context, answered: _exam.answeredCount)) return;
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go('/jlpt');
  }

  GlobalKey _keyFor(String answerKey) => _questionKeys.putIfAbsent(answerKey, GlobalKey.new);

  void _openGrid(JLPTExamDetail exam) => showJlptQuestionGrid(
        context,
        keys: exam.answerKeys,
        answered: _exam.answers.keys.toSet(),
        onJump: (index) {
          final target = _questionKeys[exam.answerKeys[index]]?.currentContext;
          if (target != null) {
            Scrollable.ensureVisible(target, duration: AppDurations.normal, alignment: 0.05);
          }
        },
      );

  Future<void> _playAudio(String url, String fileName) async {
    try {
      await _audio.toggle(url, fileName);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Không phát được file nghe: ${userMessageOf(error)}'),
          backgroundColor: AppColors.errorStrong));
    }
  }

  Widget _audioBar(String audioPath, String audioName) => ListenableBuilder(
        listenable: _audio,
        builder: (context, _) => JlptAudioBar(
          audioPath: audioPath,
          audioName: audioName,
          isPlaying: _audio.isPlaying,
          isLoading: _audio.isLoading,
          duration: _audio.duration,
          position: _audio.position,
          playAudio: _playAudio,
          onSeek: _audio.seek,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JLPTExamProvider>();
    final exam = provider.examOf(widget.examId).valueOrNull;
    return PopScope(
      // Back của Android và của trình duyệt đi qua cùng cửa với nút đóng.
      canPop: !provider.hasUnsavedWork,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: AppScaffold(
        title: exam?.title ?? widget.title,
        leading: IconButton(onPressed: _leave, tooltip: 'Rời bài thi', icon: const Icon(Icons.close)),
        actions: [
          if (exam != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: ValueListenableBuilder<int>(
                  valueListenable: provider.clock,
                  builder: (context, seconds, _) => Semantics(
                    label: seconds > 0 ? 'Còn ${_formatTime(seconds)}' : 'Hết giờ',
                    excludeSemantics: true,
                    child: SoftPill(seconds > 0 ? _formatTime(seconds) : 'Hết giờ', outlined: true),
                  ),
                ),
              ),
            ),
        ],
        body: ContentWidthLimit(
          child: AsyncView<JLPTExamDetail>(
            state: provider.examOf(widget.examId),
            onRetry: _loadExam,
            builder: (context, exam) => Column(
              children: [
                Expanded(child: SingleChildScrollView(child: Column(children: _sections(exam, provider)))),
                JlptExamBottomBar(
                  answered: provider.answeredCount,
                  total: exam.answerKeys.length,
                  submitted: provider.hasSubmitted,
                  submitting: provider.isSubmitting,
                  timeUp: provider.timeUp,
                  onOpenGrid: () => _openGrid(exam),
                  onSubmit: provider.timeUp && provider.answeredCount == 0 ? provider.restart : _submit,
                  onShowResult: () => showJlptResultSheet(context, provider),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bốn phần của đề, số câu đánh liên tục từ đầu đến cuối đề.
  List<Widget> _sections(JLPTExamDetail exam, JLPTExamProvider provider) {
    final readingStart = exam.mojiGoi.length + exam.bunpou.length;
    final listeningStart = readingStart + exam.dokkai.fold<int>(0, (sum, g) => sum + g.questions.length);
    return [
      ...buildJlptSection(context, 'Từ vựng (文字・語彙)', exam.mojiGoi, 'moji', provider,
          startIndex: 0, keyFor: _keyFor),
      ...buildJlptSection(context, 'Ngữ pháp (文法)', exam.bunpou, 'bunpou', provider,
          startIndex: exam.mojiGoi.length, keyFor: _keyFor),
      ...buildJlptGroupSection(context, 'Đọc hiểu (読解)', exam.dokkai, 'dokkai', provider,
          startIndex: readingStart, keyFor: _keyFor, audioBar: _audioBar),
      ...buildJlptGroupSection(context, 'Nghe hiểu (聴解)', exam.choukai, 'choukai', provider,
          startIndex: listeningStart, keyFor: _keyFor, audioBar: _audioBar),
      const SizedBox(height: AppSpacing.lg),
    ];
  }

  String _formatTime(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
