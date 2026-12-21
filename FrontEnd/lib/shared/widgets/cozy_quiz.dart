import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import 'content_pane.dart';
import 'cozy_controls.dart';
import 'cozy_marks.dart';
import 'line_icon.dart';
import 'reveal_on_appear.dart';

/// Bộ khung chung của mọi phiên luyện chọn đáp án (bài tập, bảng chữ, đoán nghĩa qua Hán
/// Việt, điền ngữ pháp, chặng ôn) theo bản thiết kế Japanese Cozy: đầu phiên
/// có hàng ô từng câu, phương án là thẻ giấy, chấm xong thì khoanh vòng mực đáp
/// án đúng và gạch chéo phương án chọn sai — như giáo viên chấm bài.

/// Trạng thái hiển thị của một phương án.
enum QuizChoiceState {
  /// Chưa chọn, chạm được.
  open,

  /// Đã chọn nhưng chưa chấm (chế độ Thi).
  selected,
  correct,
  wrong,

  /// Phương án còn lại sau khi chấm.
  faded;

  /// Phiên chấm ngay khi chọn: [picked] là phương án đã chọn, [answer] là đáp án.
  static QuizChoiceState of({required int index, required int? picked, required int answer}) {
    if (picked == null) return QuizChoiceState.open;
    if (index == answer) return QuizChoiceState.correct;
    if (index == picked) return QuizChoiceState.wrong;
    return QuizChoiceState.faded;
  }
}

/// Đầu phiên luyện: nút rời phiên, tên phiên, vị trí câu đang mở, một dòng
/// trạng thái (vd "Đúng 3 / 4") và hàng ô — mỗi câu một ô, có dấu đúng/sai ở
/// câu đã chấm. Quá nhiều câu thì thay hàng ô bằng thanh chạy.
class QuizHeader extends StatelessWidget {
  const QuizHeader({
    super.key,
    required this.title,
    required this.index,
    required this.total,
    required this.onClose,
    this.closeTooltip = 'Rời phiên luyện',
    this.status,
    this.verdicts,
    this.answered,
    this.pill,
    this.onJump,
  });

  final String title;

  /// Câu đang mở, tính từ 0.
  final int index;
  final int total;
  final VoidCallback onClose;
  final String closeTooltip;

  /// Dòng nhỏ bên phải số câu.
  final String? status;

  /// Kết quả chấm từng câu; `null` ở câu chưa chấm.
  final List<bool?>? verdicts;

  /// Câu đã trả lời nhưng chưa chấm (chế độ Thi): ô nền giấy, chấm sage.
  final List<bool>? answered;

  /// Viên nhãn bên phải tên phiên ("Luyện", "Thi", "N5").
  final String? pill;

  /// Chạm một ô thì mở thẳng câu đó (tính từ 0). `null` ở phiên sinh câu nối
  /// tiếp nhau, không quay lại được.
  final ValueChanged<int>? onJump;

  /// Quá chừng này câu thì ô nhỏ quá, vẽ thanh chạy thay cho hàng ô.
  static const int maxDots = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done =
        verdicts?.where((verdict) => verdict != null).length ?? answered?.where((value) => value).length ?? index;

    return ContentPane(
      padding: const EdgeInsets.fromLTRB(10, 12, 20, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CozyIconButton(
                icon: CozyIcon.close,
                tooltip: closeTooltip,
                iconSize: 22,
                color: colors.textSecondary,
                onPressed: onClose,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(size: AppTypography.body, weight: FontWeight.w800, color: colors.textPrimary),
                ),
              ),
              if (pill != null) ...[
                const SizedBox(width: AppSpacing.sm),
                SoftPill(pill!, outlined: true),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Wrap: hai con số xuống dòng khi chữ phóng to, không đẩy hàng tràn.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.sm,
                  children: [
                    Text('Câu ${index + 1} / $total',
                        style: AppTypography.ui(
                            size: AppTypography.bodySmall, weight: FontWeight.w800, color: colors.textPrimary)),
                    if (status != null)
                      Text(status!,
                          style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
                  ],
                ),
                // Ô chạm được tự có lề trên dưới để đủ chỗ cho ngón tay.
                if (total > maxDots || onJump == null) const SizedBox(height: AppSpacing.sm),
                if (total <= maxDots)
                  _Dots(total: total, index: index, verdicts: verdicts, answered: answered, onJump: onJump)
                else
                  SoftProgressBar(value: total == 0 ? 0 : done / total, fill: AppColors.progress, height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.total,
    required this.index,
    required this.verdicts,
    required this.answered,
    required this.onJump,
  });

  final int total;
  final int index;
  final List<bool?>? verdicts;
  final List<bool>? answered;
  final ValueChanged<int>? onJump;

  /// Khoảng trống trên và dưới ô khi chạm được: ô vẽ cao 22, vùng chạm cao 44.
  static const double _tapPadding = 11;

  bool _filled(int i) => verdicts?.elementAtOrNull(i) != null || (answered?.elementAtOrNull(i) ?? false);

  @override
  Widget build(BuildContext context) {
    final jump = onJump;
    if (jump == null) {
      return ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(child: _cell(context, i)),
            ],
          ],
        ),
      );
    }
    // Khe giữa các ô thuộc về vùng chạm của ô: nhiều câu thì ô hẹp, chừa khe
    // chết sẽ làm ngón tay bấm trượt.
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              label: 'Mở câu ${i + 1}, ${switch (verdicts?.elementAtOrNull(i)) {
                true => 'đúng',
                false => 'chưa đúng',
                null => _filled(i) ? 'đã trả lời' : 'chưa trả lời',
              }}',
              excludeSemantics: true,
              onTap: () => jump(i),
              child: InkWell(
                onTap: () => jump(i),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: _tapPadding),
                  child: _cell(context, i),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, int i) {
    final colors = context.colors;
    final filled = _filled(i);
    return AnimatedContainer(
      duration: AppDurations.fast,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: i == index ? colors.textPrimary : colors.border, width: 1.5),
      ),
      child: switch (verdicts?.elementAtOrNull(i)) {
        null when filled => Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: AppColors.progress, shape: BoxShape.circle),
          ),
        null => null,
        final ok => LineIcon(ok ? CozyIcon.check : CozyIcon.close,
            size: 12, strokeWidth: 3, color: colors.readable(ok ? colors.ok : colors.bad)),
      },
    );
  }
}

/// Các phương án của một câu. [large] xếp lưới hai cột chữ lớn (phương án
/// ngắn: một chữ kana, trợ từ, romaji); còn lại là danh sách dọc.
class QuizChoices extends StatelessWidget {
  const QuizChoices({
    super.key,
    required this.choices,
    required this.stateOf,
    required this.onPick,
    this.large = false,
    this.japanese = false,
    this.numbered = false,
  });

  final List<String> choices;
  final QuizChoiceState Function(int index) stateOf;

  /// `null` khi câu đã khoá.
  final ValueChanged<int>? onPick;
  final bool large;

  /// Phương án là chữ Nhật: dùng font Nhật.
  final bool japanese;

  /// Đọc "Phương án i trên n" cho trình đọc màn hình.
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    Widget choice(int index) => QuizChoice(
          label: choices[index],
          state: stateOf(index),
          large: large,
          japanese: japanese,
          position: numbered ? index + 1 : null,
          total: choices.length,
          onTap: onPick == null ? null : () => onPick!(index),
        );

    if (!large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < choices.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            choice(index),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var row = 0; row < choices.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: choice(row)),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: row + 1 < choices.length ? choice(row + 1) : const SizedBox.shrink()),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Một phương án trả lời: thẻ giấy viền mảnh; chọn thì viền sage và nền sương,
/// chấm xong thì đáp án đúng được khoanh vòng mực, phương án chọn sai bị gạch.
///
/// `InkWell` chứ không `GestureDetector`: phương án là thứ người học chạm nhiều
/// nhất trong cả app, nên nó phải có vệt chạm, trạng thái trỏ chuột, nhận được
/// tiêu điểm bàn phím, và được đọc ra là một lựa chọn trong nhóm.
class QuizChoice extends StatelessWidget {
  const QuizChoice({
    super.key,
    required this.label,
    required this.state,
    required this.onTap,
    this.large = false,
    this.japanese = false,
    this.position,
    this.total,
  });

  final String label;
  final QuizChoiceState state;
  final VoidCallback? onTap;
  final bool large;
  final bool japanese;

  /// Vị trí trong nhóm (từ 1), để đọc "Phương án i trên n".
  final int? position;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (Color border, double width) = switch (state) {
      QuizChoiceState.selected => (colors.action, 2),
      QuizChoiceState.correct => (colors.ok, 2),
      QuizChoiceState.wrong => (colors.bad, 2),
      _ => (colors.border, 1.5),
    };
    final verdict = switch (state) {
      QuizChoiceState.correct => ', đáp án đúng',
      QuizChoiceState.wrong => ', bạn chọn, chưa đúng',
      _ => '',
    };
    final chosen = state == QuizChoiceState.selected || state == QuizChoiceState.wrong;
    final icon = switch (state) {
      QuizChoiceState.correct => Icon(Icons.check_circle_rounded, size: 22, color: colors.readable(colors.ok)),
      QuizChoiceState.wrong => Icon(Icons.cancel_rounded, size: 22, color: colors.readable(colors.bad)),
      _ => null,
    };
    final weight = state == QuizChoiceState.open ? FontWeight.w600 : FontWeight.w700;

    final text = Text(
      label,
      textAlign: large ? TextAlign.center : TextAlign.start,
      style: switch ((large, japanese)) {
        (true, true) => AppTypography.japaneseDisplay(size: 34, weight: FontWeight.w700, color: colors.textPrimary),
        (true, false) => AppTypography.ui(size: 24, weight: FontWeight.w800, color: colors.textPrimary),
        (false, true) =>
          AppTypography.japaneseDisplay(size: AppTypography.subtitle, weight: weight, color: colors.textPrimary)
              .copyWith(height: 1.45),
        (false, false) =>
          AppTypography.ui(size: AppTypography.body, weight: weight, color: colors.textPrimary, height: 1.35),
      },
    );

    final content = large
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (state == QuizChoiceState.correct) const Positioned.fill(child: InkMark(circle: true)),
                if (state == QuizChoiceState.wrong) const Positioned.fill(child: InkMark(circle: false)),
                Padding(padding: const EdgeInsets.all(AppSpacing.md), child: text),
                if (chosen)
                  Positioned(
                    top: 8,
                    left: 10,
                    child: Text('Bạn chọn',
                        style: AppTypography.ui(size: 11, weight: FontWeight.w800, color: colors.textSecondary)),
                  ),
                if (icon != null) Positioned(top: 6, right: 6, child: icon),
              ],
            ),
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 12),
              child: Row(
                children: [
                  Expanded(child: text),
                  if (icon != null) ...[const SizedBox(width: AppSpacing.sm), icon],
                ],
              ),
            ),
          );

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: chosen,
      button: onTap != null,
      label: position == null ? '$label$verdict' : 'Phương án $position trên $total: $label$verdict',
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: AppDurations.fast,
        opacity: state == QuizChoiceState.faded ? 0.45 : 1,
        child: Material(
          color: state == QuizChoiceState.selected ? colors.tint : colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(large ? 18 : 16),
            side: BorderSide(color: border, width: width),
          ),
          child: InkWell(onTap: onTap, child: content),
        ),
      ),
    );
  }
}

/// Vòng mực khoanh đáp án đúng, hoặc nét gạch chéo phương án chọn sai — vẽ ra
/// một lần như nét bút, tắt hiệu ứng thì hiện ngay.
class InkMark extends StatelessWidget {
  const InkMark({super.key, required this.circle});

  final bool circle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => CustomPaint(
          painter: _InkMarkPainter(
            circle: circle,
            progress: t,
            color: (circle ? colors.ok : colors.bad).withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

class _InkMarkPainter extends CustomPainter {
  _InkMarkPainter({required this.circle, required this.progress, required this.color});

  final bool circle;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    final center = size.center(Offset.zero);
    if (circle) {
      final radius = math.min(size.width, size.height) * 0.42;
      // Vòng hơi lệch và vượt điểm đầu một chút, như khoanh bằng tay.
      final rect = Rect.fromCenter(center: center, width: radius * 2.15, height: radius * 1.95);
      canvas.drawArc(rect, -math.pi * 0.6, math.pi * 2.15 * progress, false, paint);
    } else {
      final half = math.min(size.width, size.height) * 0.3;
      final start = center + Offset(-half, half);
      final end = center + Offset(half, -half);
      canvas.drawLine(start, Offset.lerp(start, end, progress)!, paint);
    }
  }

  @override
  bool shouldRepaint(_InkMarkPainter old) => old.progress != progress || old.color != color || old.circle != circle;
}

/// Đúng hay chưa và lời giải — trên một tờ giấy có vòng tròn dấu đúng/sai.
/// [warning] cho câu "bẫy": dấu chấm than màu đất nung thay cho dấu sai.
///
/// `liveRegion` để trình đọc màn hình nói kết quả ngay khi chấm xong, không bắt
/// người học dò xuống tìm.
class QuizFeedback extends StatelessWidget {
  const QuizFeedback({
    super.key,
    required this.correct,
    required this.title,
    this.detail,
    this.child,
    this.warning = false,
  });

  final bool correct;
  final String title;
  final String? detail;

  /// Phần thêm dưới lời giải (mẫu ngữ pháp, mẹo nhớ, nút xem thêm).
  final Widget? child;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = colors.readable(warning && !correct ? colors.clay : (correct ? colors.ok : colors.bad));

    return Semantics(
      liveRegion: true,
      child: RevealOnAppear(
        child: CozyPanel(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: tone, width: 2.5)),
                    child: warning && !correct
                        ? Text('!', style: AppTypography.ui(size: 16, weight: FontWeight.w900, color: tone))
                        : LineIcon(correct ? CozyIcon.check : CozyIcon.close, size: 14, strokeWidth: 3, color: tone),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title,
                        style: AppTypography.ui(
                            size: 17, weight: FontWeight.w800, color: colors.textPrimary, height: 1.35)),
                  ),
                ],
              ),
              if (detail != null) ...[
                const SizedBox(height: 10),
                Text(detail!, style: AppTypography.ui(size: 15, color: colors.textPrimary, height: 1.53)),
              ],
              if (child != null) ...[
                const SizedBox(height: 12),
                child!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tờ giấy chứa đề: dòng nhắc nhỏ ở trên ("Đọc là gì?"), rồi nội dung câu.
class QuizPrompt extends StatelessWidget {
  const QuizPrompt({super.key, required this.hint, required this.child, this.center = false});

  final String hint;
  final Widget child;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CozyPanel(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: Column(
        crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(hint, style: AppTypography.ui(size: 13, weight: FontWeight.w700, color: colors.textSecondary)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// Nút đi tiếp ghim ở chân phiên ("Câu tiếp", "Xem kết quả").
class QuizNextBar extends StatelessWidget {
  const QuizNextBar({super.key, required this.label, required this.onPressed, this.finish = false});

  final String label;
  final VoidCallback? onPressed;

  /// Câu cuối: cờ ở đầu nút thay cho mũi tên.
  final bool finish;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ContentPane(
        padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, AppSpacing.lg),
        // ContentPane căn giữa và nới ràng buộc: kéo nút ra hết bề ngang.
        child: SizedBox(
          width: double.infinity,
          child: CozyPrimaryButton(
            label: label,
            height: 56,
            leadingIcon: finish ? CozyIcon.flag : null,
            trailingIcon: finish ? null : CozyIcon.arrowRight,
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}

/// Khung một phiên luyện: nền giấy, [header] ở trên (đầu phiên hoặc thanh
/// trên), [body] cuộn ở giữa, [bottom] ghim ở chân khi có.
class QuizScaffold extends StatelessWidget {
  const QuizScaffold({super.key, required this.header, required this.body, this.bottom});

  final Widget header;
  final Widget body;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        bottom: bottom == null,
        child: Column(
          children: [
            header,
            Expanded(child: body),
            if (bottom != null) bottom!,
          ],
        ),
      ),
    );
  }
}

/// Phần cuộn của phiên luyện: bề rộng đọc được, lề như bản thiết kế.
class QuizBody extends StatelessWidget {
  const QuizBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: ContentPane(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, AppSpacing.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}
