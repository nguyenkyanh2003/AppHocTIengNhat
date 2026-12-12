import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/state/view_state.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../models/kanji.dart';
import '../models/kanji_strokes.dart';
import '../services/kanji_mnemonic_service.dart';
import '../../../shared/widgets/cozy_controls.dart';
import '../../../shared/widgets/cozy_marks.dart';
import '../../../shared/widgets/line_icon.dart';
import 'kanji_readings_card.dart';

/// Mẹo nhớ của một chữ: gợi ý từ bộ thủ để bắt đầu một câu chuyện, và câu
/// chuyện người học tự viết (lưu trên máy). Mẹo tự nghĩ ra nhớ lâu hơn mẹo đọc.
class KanjiMnemonicCard extends StatelessWidget {
  const KanjiMnemonicCard({super.key, required this.kanji, required this.note, required this.onSave});

  final Kanji kanji;
  final ViewState<String> note;

  /// Lưu mẹo (rỗng là xoá); trả về câu báo lỗi hoặc `null`.
  final Future<String?> Function(String text) onSave;

  List<String> get _parts => KanjiStrokes.partsOf(kanji.strokeOrderSvg);

  /// Chữ tự nó là một bộ thủ (木, 人, 日): không chia nhỏ hơn được, nên phép
  /// cộng hình "木 → 木" và câu gợi ý chỉ lặp lại chính chữ đó.
  bool get _isOwnRadical {
    final radical = kanji.radical;
    return radical != null && (radical.character == kanji.character || radical.variant == kanji.character);
  }

  /// `null` khi không có gì để nói: chữ không chia thành phần và chưa có bộ thủ
  /// (hoặc bộ chưa có nghĩa). Một câu chung chung kiểu "nhìn hình chữ rồi nghĩ một
  /// cảnh" không giúp ai nhớ, nên ẩn hẳn.
  String? get _hint {
    final meaning = kanji.meaning ?? kanji.meaningEn;
    final sound = kanji.hanviet == null ? '' : ' (${kanji.hanviet})';
    final parts = _parts;
    if (parts.isNotEmpty) {
      final ending = meaning == null ? '' : ' Thử nối các phần với nghĩa “$meaning” thành một câu chuyện ngắn.';
      return 'Chữ ${kanji.character}$sound ghép từ ${_joinParts(parts)}.$ending';
    }
    final radical = kanji.radical;
    if (radical == null) return null;
    if (_isOwnRadical) {
      return 'Chữ ${kanji.character}$sound tự nó là bộ ${radical.name}, không chia nhỏ hơn. '
          'Nhớ chữ này là có sẵn một mảnh ghép của nhiều chữ khác.';
    }
    if (radical.meaning.isEmpty) return null;
    final part = radical.variant ?? radical.character;
    final ending = meaning == null ? '' : ' Thử nối “${radical.meaning}” với nghĩa “$meaning” thành một câu.';
    return 'Chữ ${kanji.character}$sound có bộ ${radical.name} $part — “${radical.meaning}”.$ending';
  }

  Future<void> _edit(BuildContext context, String current) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await showAppDialog<String>(
      context: context,
      dismissOnBarrierTap: false,
      builder: (_) => _MnemonicDialog(character: kanji.character, initial: current),
    );
    if (text == null || text.trim() == current) return;
    final error = await onSave(text);
    messenger.showSnackBar(SnackBar(
      content: Text(error ?? (text.trim().isEmpty ? 'Đã xoá mẹo nhớ.' : 'Đã lưu mẹo nhớ cho ${kanji.character}.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final saved = note.valueOrNull;
    final radical = kanji.radical;
    final parts = _parts;
    final hint = _hint;
    final showsAnatomy = parts.isNotEmpty || (radical != null && !_isOwnRadical);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: kanjiSectionDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(showsAnatomy || hint != null ? 'Cấu tạo và mẹo nhớ' : 'Mẹo nhớ', size: 12),
          const SizedBox(height: 12),
          if (parts.isNotEmpty) ...[
            _Anatomy(
              kanji: kanji,
              pieces: [
                for (final part in parts)
                  (part, part == radical?.variant || part == radical?.character ? 'bộ ${radical!.name}' : ''),
              ],
            ),
            const SizedBox(height: 12),
          ] else if (showsAnatomy) ...[
            _Anatomy(
              kanji: kanji,
              pieces: [
                (
                  radical!.variant ?? radical.character,
                  radical.meaning.isEmpty ? 'bộ ${radical.name}' : 'bộ ${radical.name} · ${radical.meaning}',
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (hint != null) ...[
            Text(hint, style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textPrimary, height: 1.5)),
            const SizedBox(height: 12),
          ],
          Text('Mẹo của riêng bạn',
              style:
                  AppTypography.ui(size: AppTypography.caption, weight: FontWeight.w800, color: colors.textSecondary)),
          const SizedBox(height: 6),
          if (saved != null && saved.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: colors.tint, borderRadius: BorderRadius.circular(12)),
              child: Text(saved,
                  semanticsLabel: 'Mẹo của bạn: $saved',
                  style: AppTypography.ui(
                      size: AppTypography.bodySmall, weight: FontWeight.w600, color: colors.textPrimary, height: 1.5)),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: CozyTextLink(label: 'Sửa mẹo', onPressed: () => _edit(context, saved)),
            ),
          ] else if (saved != null)
            _EmptyNote(onTap: () => _edit(context, ''))
          else if (note.errorOrNull != null)
            Text('Chưa đọc được mẹo đã lưu trên máy này.',
                style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
        ],
      ),
    );
  }
}

String _joinParts(List<String> parts) =>
    parts.length == 1 ? parts.first : '${parts.sublist(0, parts.length - 1).join(', ')} và ${parts.last}';

/// Phép cộng hình: các thành phần của chữ (宀 + 豕 = 家), hoặc chỉ bộ thủ → chữ
/// khi dữ liệu chưa chia thành phần. Chữ đích nền xanh nhạt, kèm âm Hán Việt.
class _Anatomy extends StatelessWidget {
  const _Anatomy({required this.kanji, required this.pieces});

  final Kanji kanji;

  /// (thành phần, nhãn dưới); nhãn rỗng thì chỉ hiện hình.
  final List<(String, String)> pieces;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final single = pieces.length == 1;
    final operatorStyle = AppTypography.ui(size: 18, weight: FontWeight.w800, color: colors.textSecondary);
    Widget gap(String sign) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Center(
            child: single
                ? LineIcon(CozyIcon.arrowRight, size: 18, color: colors.textSecondary)
                : Text(sign, style: operatorStyle),
          ),
        );

    return Semantics(
      label: single
          ? 'Chữ ${kanji.character} có bộ ${pieces.first.$1}, ${pieces.first.$2}'
          : 'Chữ ${kanji.character} ghép từ ${_joinParts([for (final piece in pieces) piece.$1])}',
      excludeSemantics: true,
      // Các ô cao bằng nhau dù ô nào có nhãn, ô nào không.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (part, label)) in pieces.indexed) ...[
              if (index > 0) gap('+'),
              Expanded(child: _Piece(char: part, label: label, background: colors.surfaceVariant)),
            ],
            gap('='),
            Expanded(
              child: _Piece(
                char: kanji.character,
                label: kanji.hanviet?.toUpperCase() ?? '',
                background: colors.tint,
                strong: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({required this.char, required this.label, required this.background, this.strong = false});

  final String char;
  final String label;
  final Color background;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(char,
              style: AppTypography.japaneseDisplay(size: 28, color: colors.textPrimary)
                  .copyWith(fontWeight: strong ? FontWeight.w700 : FontWeight.w500, height: 1.3)),
          if (label.isNotEmpty)
            Text(label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                    size: AppTypography.caption,
                    weight: strong ? FontWeight.w800 : FontWeight.w700,
                    color: strong ? colors.textPrimary : colors.textSecondary)),
        ],
      ),
    );
  }
}

/// Ô viền nét đứt mời viết mẹo đầu tiên; chạm để mở hộp thoại.
class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: Material(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: DashedBox(
            radius: 12,
            color: colors.border,
            width: 1.5,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  LineIcon(CozyIcon.pencil, size: 18, color: colors.textSecondary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('Viết mẹo của bạn',
                        style: AppTypography.ui(size: AppTypography.bodySmall, color: colors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MnemonicDialog extends StatefulWidget {
  const _MnemonicDialog({required this.character, required this.initial});

  final String character;
  final String initial;

  @override
  State<_MnemonicDialog> createState() => _MnemonicDialogState();
}

class _MnemonicDialogState extends State<_MnemonicDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Mẹo nhớ chữ ${widget.character}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 3,
        maxLines: 5,
        maxLength: KanjiMnemonicService.maxLength,
        decoration: const InputDecoration(
          hintText: 'Vd: 休 — người (亻) tựa vào cây (木) để nghỉ.',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Huỷ')),
        if (widget.initial.isNotEmpty)
          TextButton(onPressed: () => Navigator.of(context).pop(''), child: const Text('Xoá')),
        FilledButton(onPressed: () => Navigator.of(context).pop(_controller.text), child: const Text('Lưu')),
      ],
    );
  }
}
