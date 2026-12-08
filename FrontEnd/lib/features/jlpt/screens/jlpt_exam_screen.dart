import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';

import '../../../core/audio/audio_source_resolver.dart';
import '../providers/jlpt_exam_provider.dart';
import '../models/jlpt_models.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/content_pane.dart';
import '../../../app/theme/app_tokens.dart';
import '../widgets/jlpt_audio_bar.dart';
import '../widgets/jlpt_exam_sections.dart';
import '../widgets/jlpt_result_sheet.dart';
import '../../streaks/providers/streak_provider.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../core/state/view_state.dart';

class JLPTExamScreen extends StatefulWidget {
  final String examId;
  final String title;
  const JLPTExamScreen({super.key, required this.examId, required this.title});

  @override
  State<JLPTExamScreen> createState() => _JLPTExamScreenState();
}

class _JLPTExamScreenState extends State<JLPTExamScreen> {
  late AudioPlayer _audioPlayer;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  final Map<String, Source> _sources = {};

  /// File nghe đang nạp trong trình phát; nghe hết thì trình phát nhả nguồn ra.
  String? _loadedUrl;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });
      }
    });
    _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _audioPlayer.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _audioPlayer.onPlayerComplete.listen((_) {
      _loadedUrl = null;
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadExam();
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadExam() => context.read<JLPTExamProvider>().loadExam(widget.examId);

  Future<void> _submit() async {
    final provider = context.read<JLPTExamProvider>();
    final error = await provider.submit();
    if (!mounted) return;
    if (error == null) {
      // XP và chuỗi ngày trên trang chủ, hồ sơ cập nhật ngay, không chờ mở lại app.
      context.read<StreakProvider>().loadStreak();
      showJlptResultSheet(context, provider);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.errorStrong));
    }
  }

  /// Phát hoặc tạm dừng file nghe [audioUrl] (model đã đổi sang URL tuyệt đối).
  ///
  /// Nguồn phát do adapter theo nền tảng quyết định: trình duyệt phát thẳng từ
  /// URL, nền tảng có hệ thống tệp thì tải về thư mục tạm rồi phát từ tệp. Màn
  /// hình này không được biết `File` hay `DeviceFileSource` là gì. Mỗi URL chỉ
  /// tải một lần; bấm lại sau khi tạm dừng thì nghe tiếp từ chỗ dừng.
  Future<void> _playAudio(String audioUrl, String fileName) async {
    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
        return;
      }
      if (_loadedUrl == audioUrl) {
        await _audioPlayer.resume();
        return;
      }

      setState(() => _isLoading = true);
      final source = _sources[audioUrl] ??= await resolveAudioSource(url: audioUrl, fileName: fileName);

      await _audioPlayer.stop();
      await _audioPlayer.setSource(source);
      _loadedUrl = audioUrl;
      await _audioPlayer.resume();
    } catch (e) {
      debugPrint('Audio error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Không phát được file nghe: ${userMessageOf(e)}'),
              backgroundColor: AppColors.errorStrong),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: widget.title,
      actions: [
        Consumer<JLPTExamProvider>(
          builder: (context, p, _) => Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Semantics(
                label: 'Còn ${_formatTime(p.secondsLeft)}',
                excludeSemantics: true,
                child: SoftPill(_formatTime(p.secondsLeft), outlined: true),
              ),
            ),
          ),
        )
      ],
      body: ContentWidthLimit(
        child: Consumer<JLPTExamProvider>(
          builder: (context, provider, _) => AsyncView<JLPTExamDetail>(
            state: provider.examOf(widget.examId),
            onRetry: _loadExam,
            builder: (context, exam) => Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      ...buildJlptSection(context, 'Từ vựng (文字・語彙)',
                          exam.mojiGoi, 'moji', provider,
                          startIndex: 0),
                      ...buildJlptSection(context, 'Ngữ pháp (文法)', exam.bunpou,
                          'bunpou', provider,
                          startIndex: exam.mojiGoi.length),
                      ...buildJlptGroupSection(context, 'Đọc hiểu (読解)',
                          exam.dokkai, 'dokkai', provider,
                          startIndex: exam.mojiGoi.length + exam.bunpou.length,
                          audioBar: _audioBar),
                      ...buildJlptGroupSection(context, 'Nghe hiểu (聴解)',
                          exam.choukai, 'choukai', provider,
                          startIndex: exam.mojiGoi.length +
                              exam.bunpou.length +
                              _countGroupQuestions(exam.dokkai),
                          audioBar: _audioBar),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
                    child: SizedBox(
                      width: double.infinity,
                      child: CozyPrimaryButton(
                        label: provider.hasSubmitted ? 'Đã nộp' : 'Nộp bài',
                        height: 50,
                        fontSize: AppTypography.body,
                        busy: provider.isSubmitting,
                        onPressed: provider.hasSubmitted ? null : _submit,
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _countGroupQuestions(List<JLPTGroupQuestion> groups) {
    return groups.fold(0, (sum, g) => sum + g.questions.length);
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  Widget _audioBar(String audioPath, String audioName) => JlptAudioBar(
      audioPath: audioPath,
      audioName: audioName,
      isPlaying: _isPlaying,
      isLoading: _isLoading,
      duration: _duration,
      position: _position,
      playAudio: _playAudio,
      onSeek: _audioPlayer.seek);
}
