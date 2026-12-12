import 'dart:math';

import 'package:flutter/widgets.dart' show StringCharacters;

import 'grammar.dart';

/// Số câu một lượt luyện điền mẫu ngữ pháp.
const grammarClozeSize = 10;

/// Một câu điền: câu ví dụ của một mẫu ngữ pháp bị che đúng phần mẫu đó, chọn
/// phần còn thiếu trong vài mẫu khác cùng cấp độ.
///
/// Không vào SRS: lịch ôn chỉ nhận từ vựng và chữ Hán (out-of-scope.md).
class GrammarCloze {
  const GrammarCloze({
    required this.grammar,
    required this.before,
    required this.after,
    required this.choices,
    required this.answer,
    this.translation,
  });

  final Grammar grammar;

  /// Phần câu trước và sau chỗ trống.
  final String before;
  final String after;
  final List<String> choices;

  /// Vị trí của đáp án đúng trong [choices].
  final int answer;

  /// Nghĩa tiếng Việt của câu. Chỉ hiện sau khi trả lời: câu dịch thường dịch
  /// luôn phần bị che ("Tôi **đã từng** đến Nhật"), hiện trước là lộ đáp án.
  final String? translation;

  String get answerText => choices[answer];
  String get sentence => '$before$answerText$after';
}

final _japaneseOnly = RegExp(r'^[぀-ヿ㐀-䶿一-鿿ｦ-ﾟ々ー]+$');

/// Ngoặc chú thích bằng chữ Latin: "(mục đích)", "(ga)". Ngoặc chứa chữ Nhật
/// ("（よ）う", "(〜られる)") giữ lại, dấu ngoặc thành chỗ ngắt.
final _brackets = RegExp(r'[(（][^)）]*[A-Za-zÀ-ỹ][^)）]*[)）]');

/// Mọi thứ không phải chữ Nhật làm dấu ngắt: "/", "〜", "+", khoảng trắng, chữ Latin.
final _separators = RegExp(r'[^぀-ヿ㐀-䶿一-鿿ｦ-ﾟ々ー]+');

/// Cụm chữ Nhật trong một chuỗi mô tả mẫu: "〜が好きです / 上手です" → [が好きです, 上手です].
List<String> _japaneseRuns(String text) => text
    .replaceAll(_brackets, ' ')
    .split(_separators)
    .where((run) => run.isNotEmpty && _japaneseOnly.hasMatch(run))
    .toList();

/// Những dạng chữ của một mẫu: lấy từ tên mẫu; tên không có chữ Nhật (vd "Tôn
/// kính ngữ (尊敬語)") thì lấy từ cấu trúc.
List<String> grammarForms(Grammar grammar) {
  final fromTitle = _japaneseRuns(grammar.title);
  return fromTitle.isNotEmpty ? fromTitle : _japaneseRuns(grammar.pattern);
}

/// Câu và nghĩa của một ví dụ; ví dụ được lưu dạng "câu\nnghĩa".
(String, String?) _splitExample(String example) {
  final lines = example.split('\n');
  final translation = lines.skip(1).join(' ').trim();
  return (lines.first.trim(), translation.isEmpty ? null : translation);
}

class _Blank {
  const _Blank(this.grammar, this.before, this.form, this.after, this.translation, {required this.stem});

  final Grammar grammar;
  final String before;
  final String form;
  final String after;
  final String? translation;

  /// Che gốc của dạng (câu chia khác dạng ghi ở tên mẫu): phương án sai cũng
  /// phải là gốc, không thì nhìn đuôi là biết đáp án.
  final bool stem;
}

final _hiragana = RegExp(r'^[぀-ゟ]');
const _verbEndings = 'るうくすつぬむぶぐ';

/// Gốc chia của một dạng động từ: "てしまいます" → "てしまい", "ことができる" →
/// "ことができ", "てもらう" → "てもら". Không phải dạng động từ thì `null`.
String? grammarStem(String form) {
  // "そうです", "んです" kết thúc bằng す nhưng không phải động từ.
  if (form.endsWith('です')) return null;
  final stem = form.endsWith('ます')
      ? form.substring(0, form.length - 2)
      : _verbEndings.contains(form.characters.last)
          ? form.substring(0, form.length - 1)
          : null;
  return stem != null && stem.length >= 2 ? stem : null;
}

/// Loại của một dạng mẫu, đoán từ đuôi: phương án sai cùng loại với đáp án thì
/// không loại được nhờ ngữ pháp bề mặt (chỗ trống cần trợ từ mà phương án lại là
/// một vị ngữ "〜なければなりません").
enum GrammarFormKind {
  /// Kết thúc câu bằng です / でしょう / だ: "そうです", "はずです".
  copula,

  /// Vị ngữ chia được: "ことができる", "てしまいます", "ほうがいい".
  predicate,

  /// Trợ từ, liên từ nối câu: "から", "ので", "ても", "ながら", "たら".
  connective,
}

final _copulaEnding = RegExp(r'(です|でした|でしょう|だ)$');
final _predicateEnding = RegExp(r'(ます|ません|ました|ましょう|[るうくすつぬむぶぐい])$');

GrammarFormKind grammarFormKind(String form) {
  if (_copulaEnding.hasMatch(form)) return GrammarFormKind.copula;
  // "と", "まで" quá ngắn để là vị ngữ dù đuôi trùng.
  if (form.characters.length >= 3 && _predicateEnding.hasMatch(form)) return GrammarFormKind.predicate;
  return GrammarFormKind.connective;
}

/// Che phần dài nhất của câu khớp một dạng của mẫu; không có thì che gốc chia
/// của dạng khi sau nó là đuôi chia (ことができ|ます). Không khớp gì thì câu đó
/// không dùng được.
_Blank? _blankOf(Grammar grammar, List<String> forms, String example) {
  final (sentence, translation) = _splitExample(example);
  final content = sentence.replaceAll(RegExp(r'[。、！？!?\s]'), '').length;
  final sorted = [...forms]..sort((a, b) => b.length.compareTo(a.length));
  for (final form in sorted) {
    final at = sentence.indexOf(form);
    // Che cả câu thì không còn ngữ cảnh để đoán.
    if (at < 0 || form.length >= content) continue;
    return _Blank(grammar, sentence.substring(0, at), form, sentence.substring(at + form.length), translation,
        stem: false);
  }
  for (final form in sorted) {
    final stem = grammarStem(form);
    if (stem == null) continue;
    final at = sentence.indexOf(stem);
    final after = at < 0 ? '' : sentence.substring(at + stem.length);
    if (at < 0 || !_hiragana.hasMatch(after) || stem.length >= content) continue;
    return _Blank(grammar, sentence.substring(0, at), stem, after, translation, stem: true);
  }
  return null;
}

/// Một lượt điền mẫu từ các mẫu [grammars] (thường là cả một cấp độ).
///
/// Mỗi mẫu góp nhiều nhất một câu, để lượt trải qua nhiều mẫu. Phương án sai
/// là dạng của mẫu khác, ưu tiên cùng loại với đáp án ([grammarFormKind]) rồi
/// dài gần bằng đáp án, để không đoán được bằng loại từ hay độ dài. Mẫu nào
/// không đủ hai phương án sai thì bỏ.
List<GrammarCloze> buildGrammarCloze(List<Grammar> grammars, {Random? random, int size = grammarClozeSize}) {
  final rng = random ?? Random();
  final formsOf = {for (final grammar in grammars) grammar.id: grammarForms(grammar)};

  final blanksByGrammar = <String, List<_Blank>>{};
  for (final grammar in grammars) {
    final forms = formsOf[grammar.id]!;
    if (forms.isEmpty) continue;
    for (final example in grammar.examples) {
      final blank = _blankOf(grammar, forms, example);
      if (blank != null) (blanksByGrammar[grammar.id] ??= []).add(blank);
    }
  }

  // Chỉ những dạng thật sự che được trong một câu mới làm phương án sai; câu
  // che gốc thì lấy gốc chia của mọi dạng động từ của mẫu khác.
  final usedForms = <String, Set<String>>{
    for (final MapEntry(:key, :value) in blanksByGrammar.entries)
      key: {
        for (final blank in value)
          if (!blank.stem) blank.form
      },
  };
  final stems = <String, Set<String>>{
    for (final grammar in grammars) grammar.id: {...formsOf[grammar.id]!.map(grammarStem).whereType<String>()},
  };

  // Phương án sai ghép vào mà thành đúng một câu có sẵn thì cũng là câu đúng.
  final knownSentences = {
    for (final grammar in grammars)
      for (final example in grammar.examples) _splitExample(example).$1,
  };

  final picked = [for (final blanks in blanksByGrammar.values) blanks[rng.nextInt(blanks.length)]]..shuffle(rng);
  final questions = <GrammarCloze>[];
  for (final blank in picked) {
    if (questions.length >= size) break;
    final own = {...formsOf[blank.grammar.id]!, ...stems[blank.grammar.id]!};
    final pool = {
      for (final MapEntry(:key, :value) in (blank.stem ? stems : usedForms).entries)
        if (key != blank.grammar.id)
          ...value
              .where((form) => !own.contains(form) && !knownSentences.contains('${blank.before}$form${blank.after}')),
    }.toList()
      ..shuffle(rng)
      ..sort((a, b) => (a.length - blank.form.length).abs().compareTo((b.length - blank.form.length).abs()));
    // Gốc chia đều là vị ngữ nên chỉ chia loại khi che nguyên dạng. Cùng loại
    // lấy trước, thiếu mới bù loại khác; trong mỗi nhóm lấy 6 dạng dài gần nhất
    // rồi trộn, để cùng một câu không luôn cùng phương án.
    final kind = grammarFormKind(blank.form);
    bool sameKind(String form) => blank.stem || grammarFormKind(form) == kind;
    final same = pool.where(sameKind).take(6).toList()..shuffle(rng);
    final other = pool.where((form) => !sameKind(form)).take(6).toList()..shuffle(rng);
    final distractors = [...same, ...other].take(3).toList();
    if (distractors.length < 2) continue;

    final choices = [blank.form, ...distractors]..shuffle(rng);
    questions.add(GrammarCloze(
      grammar: blank.grammar,
      before: blank.before,
      after: blank.after,
      choices: choices,
      answer: choices.indexOf(blank.form),
      translation: blank.translation,
    ));
  }
  return questions;
}
