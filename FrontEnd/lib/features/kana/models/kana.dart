/// Bảng chữ cái tiếng Nhật: hiragana và katakana cùng một bảng âm.
///
/// Bảng cố định nên nằm trong code, không tải từ server. Chỉ ghi hiragana;
/// katakana suy ra bằng mã Unicode — hai khối chữ xếp cùng thứ tự, lệch nhau
/// đúng `0x60` (あ U+3042 → ア U+30A2).
library;

enum KanaScript {
  hiragana('Hiragana', 'ひらがな'),
  katakana('Katakana', 'カタカナ');

  const KanaScript(this.label, this.native);

  final String label;
  final String native;
}

/// Một âm: chữ hiragana và cách đọc Latin (Hepburn).
class Kana {
  const Kana(this.hiragana, this.romaji);

  final String hiragana;
  final String romaji;

  String get katakana => String.fromCharCodes(hiragana.runes.map(_toKatakana));

  String of(KanaScript script) => script == KanaScript.hiragana ? hiragana : katakana;

  static int _toKatakana(int rune) => rune >= 0x3041 && rune <= 0x3096 ? rune + 0x60 : rune;
}

/// Một hàng của bảng, gọi theo chữ đầu hàng ("hàng か"). Ô `null` là chỗ trống
/// của bảng truyền thống (hàng や chỉ có ya, yu, yo).
class KanaRow {
  const KanaRow(this.cells);

  final List<Kana?> cells;

  Iterable<Kana> get kana => cells.whereType<Kana>();

  /// Tên hàng theo chữ đầu tiên, ở đúng loại chữ đang xem.
  String labelOf(KanaScript script) => kana.first.of(script);
}

/// Ba phần của bảng, theo thứ tự người mới học: âm cơ bản, âm đục, âm ghép.
class KanaSection {
  const KanaSection(this.title, this.columns, this.rows);

  final String title;
  final int columns;
  final List<KanaRow> rows;

  Iterable<Kana> get kana => rows.expand((row) => row.kana);
}

KanaRow _row(String hiragana, String romaji) {
  final readings = romaji.split(' ');
  final cells = <Kana?>[];
  var index = 0;
  for (final reading in readings) {
    if (reading == '-') {
      cells.add(null);
    } else {
      // Âm ghép (きゃ) là hai chữ: chữ thứ hai là ゃゅょ nhỏ.
      final glyphs = hiragana.substring(index).runes.toList();
      final length = glyphs.length > 1 && _small.contains(glyphs[1]) ? 2 : 1;
      cells.add(Kana(String.fromCharCodes(glyphs.take(length)), reading));
      index += length;
    }
  }
  return KanaRow(cells);
}

const _small = {0x3083, 0x3085, 0x3087};

final List<KanaSection> kanaChart = [
  KanaSection('Âm cơ bản', 5, [
    _row('あいうえお', 'a i u e o'),
    _row('かきくけこ', 'ka ki ku ke ko'),
    _row('さしすせそ', 'sa shi su se so'),
    _row('たちつてと', 'ta chi tsu te to'),
    _row('なにぬねの', 'na ni nu ne no'),
    _row('はひふへほ', 'ha hi fu he ho'),
    _row('まみむめも', 'ma mi mu me mo'),
    _row('やゆよ', 'ya - yu - yo'),
    _row('らりるれろ', 'ra ri ru re ro'),
    _row('わを', 'wa - - - wo'),
    _row('ん', 'n - - - -'),
  ]),
  KanaSection('Âm đục', 5, [
    _row('がぎぐげご', 'ga gi gu ge go'),
    _row('ざじずぜぞ', 'za ji zu ze zo'),
    _row('だぢづでど', 'da ji zu de do'),
    _row('ばびぶべぼ', 'ba bi bu be bo'),
    _row('ぱぴぷぺぽ', 'pa pi pu pe po'),
  ]),
  KanaSection('Âm ghép', 3, [
    _row('きゃきゅきょ', 'kya kyu kyo'),
    _row('しゃしゅしょ', 'sha shu sho'),
    _row('ちゃちゅちょ', 'cha chu cho'),
    _row('にゃにゅにょ', 'nya nyu nyo'),
    _row('ひゃひゅひょ', 'hya hyu hyo'),
    _row('みゃみゅみょ', 'mya myu myo'),
    _row('りゃりゅりょ', 'rya ryu ryo'),
    _row('ぎゃぎゅぎょ', 'gya gyu gyo'),
    _row('じゃじゅじょ', 'ja ju jo'),
    _row('びゃびゅびょ', 'bya byu byo'),
    _row('ぴゃぴゅぴょ', 'pya pyu pyo'),
  ]),
];

/// Mọi hàng theo thứ tự học, từ hàng あ tới hàng ぴゃ.
List<KanaRow> get kanaRows => [for (final section in kanaChart) ...section.rows];

/// Mọi âm trong bảng.
List<Kana> get allKana => [for (final row in kanaRows) ...row.kana];
