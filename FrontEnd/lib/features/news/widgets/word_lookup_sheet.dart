import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import '../../../shared/widgets/pronounce.dart';
import '../models/news_reading.dart';

/// Chạm một từ trong bài: mặt chữ, cách đọc, Hán Việt, nghĩa, nghe và đưa vào
/// lịch ôn. Chạm chữ Hán đứng lẻ thì chỉ có âm Hán Việt và nghĩa của chữ.
Future<void> showWordLookup(
  BuildContext context, {
  required ReadingSegment segment,
  required bool inReview,
  required Future<bool> Function(String vocabularyId) onAddToReview,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => WordLookupSheet(segment: segment, inReview: inReview, onAddToReview: onAddToReview),
    );

class WordLookupSheet extends StatefulWidget {
  const WordLookupSheet({super.key, required this.segment, required this.inReview, required this.onAddToReview});

  final ReadingSegment segment;
  final bool inReview;
  final Future<bool> Function(String vocabularyId) onAddToReview;

  @override
  State<WordLookupSheet> createState() => _WordLookupSheetState();
}

class _WordLookupSheetState extends State<WordLookupSheet> {
  late bool _inReview = widget.inReview;
  bool _adding = false;
  bool _failed = false;

  Future<void> _add(ReadingWord word) async {
    setState(() {
      _adding = true;
      _failed = false;
    });
    final added = await widget.onAddToReview(word.id);
    if (!mounted) return;
    setState(() {
      _adding = false;
      _inReview = added;
      _failed = !added;
    });
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.segment.word;
    final kanji = widget.segment.kanji;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: word != null
            ? _word(context, word)
            : kanji != null
                ? _kanji(context, kanji)
                : const SizedBox.shrink(),
      ),
    );
  }

  Widget _word(BuildContext context, ReadingWord word) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          text: word.word,
          reading: word.reading.isEmpty || word.reading == word.word ? null : word.reading,
          level: word.level,
          onListen: () => pronounce(
            context,
            text: word.reading.isEmpty ? word.word : word.reading,
            hint: 'Cách đọc ở trên vẫn đọc theo được.',
          ),
        ),
        const SizedBox(height: 12),
        if (word.hanviet case final hanviet?) ...[
          _HanViet(hanviet),
          const SizedBox(height: 8),
        ],
        for (final (index, meaning) in word.meanings.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              word.meanings.length > 1 ? '${index + 1}. ${meaning.meaning}' : meaning.meaning,
              style: AppTypography.ui(
                  size: index == 0 ? AppTypography.subtitle : AppTypography.body,
                  weight: index == 0 ? FontWeight.w700 : FontWeight.w600,
                  color: colors.textPrimary,
                  height: 1.4),
            ),
          ),
        const SizedBox(height: 12),
        if (_inReview)
          CozyOutlineButton(
            label: 'Đã có trong lịch ôn',
            leadingIcon: CozyIcon.check,
            foreground: colors.primaryStrong,
            onPressed: null,
          )
        else
          CozyPrimaryButton(
            label: 'Thêm vào ôn tập',
            leadingIcon: CozyIcon.plus,
            height: 50,
            fontSize: 15,
            busy: _adding,
            onPressed: word.id.isEmpty ? null : () => _add(word),
          ),
        if (_failed) ...[
          AppGap.sm,
          Text(
            'Chưa thêm được. Kiểm tra đã đăng nhập và có mạng rồi bấm lại.',
            style: AppTypography.ui(size: 13, color: colors.readable(colors.error)),
          ),
        ],
      ],
    );
  }

  Widget _kanji(BuildContext context, ReadingKanji kanji) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(text: kanji.character),
        const SizedBox(height: 12),
        if (kanji.hanviet case final hanviet?) ...[
          _HanViet(hanviet),
          const SizedBox(height: 8),
        ],
        Text(
          kanji.meaning ?? 'Từ điển chưa có nghĩa của chữ này.',
          style: AppTypography.ui(size: AppTypography.subtitle, weight: FontWeight.w700, color: colors.textPrimary),
        ),
        AppGap.sm,
        Text(
          'Chữ này đứng một mình trong bài; ghép với chữ bên cạnh có thể thành từ khác nghĩa.',
          style: AppTypography.ui(size: 13, color: colors.textSecondary, height: 1.4),
        ),
      ],
    );
  }
}

/// Mặt chữ to, cách đọc nhỏ phía trên, cấp độ — và nút nghe tròn bên phải.
class _Heading extends StatelessWidget {
  const _Heading({required this.text, this.reading, this.level, this.onListen});

  final String text;
  final String? reading;
  final String? level;
  final VoidCallback? onListen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (reading != null)
                Text(reading!,
                    style: AppTypography.japaneseDisplay(size: 15, color: colors.textSecondary)
                        .copyWith(letterSpacing: 1)),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(text,
                      style: AppTypography.japaneseDisplay(size: 40, weight: FontWeight.w700, color: colors.textPrimary)
                          .copyWith(height: 1.2)),
                  if (level != null) SoftPill(level!),
                ],
              ),
            ],
          ),
        ),
        if (onListen != null)
          Tooltip(
            message: 'Nghe',
            child: Semantics(
              button: true,
              label: 'Nghe',
              excludeSemantics: true,
              onTap: onListen,
              child: Material(
                color: colors.surfaceVariant,
                shape: CircleBorder(side: BorderSide(color: colors.border, width: 1.5)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onListen,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(child: LineIcon(CozyIcon.speaker, size: 22, color: colors.primary)),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Âm Hán Việt viết hoa, gạch chân cát.
class _HanViet extends StatelessWidget {
  const _HanViet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.sand, width: 3))),
        child: Text(text.toUpperCase(),
            style: AppTypography.ui(size: 13, weight: FontWeight.w900, color: colors.textPrimary, letterSpacing: 2)),
      ),
    );
  }
}
