import 'dart:convert';

import 'package:flutter/services.dart';

import '../../kanji/models/kanji_strokes.dart';

/// Nét viết của bảng Kana, đi kèm app trong `assets/kana/kana_strokes.json`
/// (xuất từ KanjiVG bằng `BackEnd/scripts/export-kana-strokes.js`). Cùng dạng
/// SVG rút gọn với nét Kanji nên đọc bằng [KanjiStrokes.parse].
class KanaStrokesService {
  KanaStrokesService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const asset = 'assets/kana/kana_strokes.json';

  final AssetBundle _bundle;
  Map<String, Object?>? _strokes;

  /// Nét của [character]; `null` khi bảng không có chữ đó (âm ghép là hai chữ).
  Future<KanjiStrokes?> strokesOf(String character) async {
    final strokes = _strokes ??= Map<String, Object?>.from(
      (jsonDecode(await _bundle.loadString(asset)) as Map)['strokes'] as Map,
    );
    final svg = strokes[character];
    return svg is String ? KanjiStrokes.parse(svg) : null;
  }
}
