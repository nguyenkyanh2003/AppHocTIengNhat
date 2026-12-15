import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:apphoctiengnnhat/app/theme/app_tokens.dart';
import 'package:apphoctiengnnhat/core/network/api_client.dart';
import 'package:apphoctiengnnhat/core/state/view_state.dart';
import 'package:apphoctiengnnhat/features/kanji/services/kanji_service.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson_progress.dart';
import 'package:apphoctiengnnhat/features/lessons/models/lesson_study_step.dart';
import 'package:apphoctiengnnhat/features/lessons/models/quick_quiz.dart';
import 'package:apphoctiengnnhat/features/lessons/providers/lesson_study_session.dart';
import 'package:apphoctiengnnhat/features/lessons/providers/lesson_progress_provider.dart';
import 'package:apphoctiengnnhat/features/lessons/providers/lesson_provider.dart';
import 'package:apphoctiengnnhat/features/lessons/screens/lesson_study_screen.dart';
import 'package:apphoctiengnnhat/features/streaks/providers/streak_provider.dart';
import 'package:apphoctiengnnhat/features/lessons/services/lesson_progress_service.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/detail/lesson_roadmap.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/lesson_content_chips.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/study/study_finish_step.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/study/study_kanji_step.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/study/study_quiz_step.dart';
import 'package:apphoctiengnnhat/features/lessons/widgets/study/study_vocabulary_step.dart';
import 'package:apphoctiengnnhat/features/srs/models/srs_progress.dart';

const _words = [
  ('w1', '名前', 'なまえ', 'tên'),
  ('w2', '国', 'くに', 'đất nước'),
  ('w3', '仕事', 'しごと', 'công việc'),
  ('w4', '学生', 'がくせい', 'học sinh'),
  ('w5', '先生', 'せんせい', 'giáo viên'),
  ('w6', '友達', 'ともだち', 'bạn bè'),
];

const _kanjis = [
  ('k1', '学', 'Học', 'Học, học tập'),
  ('k2', '生', 'Sinh', 'Sống, sinh ra'),
];

LessonDetail _detail({bool videos = true, int words = 6, bool dialogue = true, int kanjis = 0}) => LessonDetail.fromJson({
      '_id': 'l1',
      'title': 'Tình huống: Tự giới thiệu',
      'level': 'N5',
      'situation': 'self_introduction',
      'description': 'Chào hỏi khi gặp lần đầu.',
      'can_do_goals': ['Chào hỏi lịch sự'],
      'dialogue': dialogue
          ? [
              {'speaker': 'Linh', 'text_ja': 'はじめまして。', 'reading': 'はじめまして。', 'text_vi': 'Rất vui được gặp.'},
            ]
          : [],
      'videos': videos
          ? [
              {'title': 'Chào buổi sáng', 'url': '/uploads/a.mp4'},
              {'title': 'Làm quen', 'url': '/uploads/b.mp4'},
            ]
          : [],
      'tuvungs': [
        for (final (id, word, kana, meaning) in _words.take(words))
          {'_id': id, 'word': word, 'hiragana': kana, 'meaning': meaning},
      ],
      'kanjis': [
        for (final (id, character, hanviet, meaning) in _kanjis.take(kanjis))
          {
            '_id': id,
            'character': character,
            'hanviet': hanviet,
            'meaning': meaning,
            'onyomi': ['ガク'],
            'kunyomi': ['まな(ぶ)'],
          },
      ],
    });

LessonProgress _progress({
  bool completed = false,
  List<String> learned = const [],
  List<String> learnedKanji = const [],
}) =>
    LessonProgress.fromJson({
      '_id': 'p1',
      'lesson': 'l1',
      'is_completed': completed,
      'completed_vocabularies': learned.length,
      'total_vocabularies': 6,
      'learned_vocabulary_ids': learned,
      'completed_kanjis': learnedKanji.length,
      'total_kanjis': 2,
      'learned_kanji_ids': learnedKanji,
    });

/// Service giả: ghi lại lời gọi, ném lỗi (như service thật khi mất mạng) theo
/// cờ để kiểm đường lỗi.
class _FakeProgressService extends LessonProgressService {
  _FakeProgressService({this.learned = const [], this.learnedKanji = const []});

  final List<String> learned;
  final List<String> learnedKanji;
  final List<String> itemTypes = [];
  final List<String> updated = [];
  final List<String> unmarked = [];
  int completions = 0;
  bool failUpdates = false;
  bool failComplete = false;

  @override
  Future<LessonProgress> startLesson(String lessonId) async =>
      _progress(learned: learned, learnedKanji: learnedKanji);

  @override
  Future<LessonProgress> updateProgress({
    required String lessonId,
    required String itemType,
    required String itemId,
    required bool completed,
  }) async {
    (completed ? updated : unmarked).add(itemId);
    itemTypes.add(itemType);
    if (failUpdates) throw NetworkException('Mất mạng');
    return _progress(learned: [...learned, itemId]);
  }

  @override
  Future<LessonProgress> completeLesson(String lessonId) async {
    completions++;
    if (failComplete) throw NetworkException('Mất mạng');
    return _progress(completed: true);
  }
}

/// Thêm vào ôn tập giả: ghi lại chữ đã gửi, ném lỗi với chữ nằm trong [failing].
class _FakeKanjiService extends KanjiService {
  final List<String> added = [];
  final Set<String> failing = {};

  @override
  Future<SrsProgress> addToReview(String id) async {
    if (failing.contains(id)) throw NetworkException('mất mạng');
    added.add(id);
    return SrsProgress(
      id: 'p-$id',
      itemId: id,
      itemType: SrsProgress.itemTypeKanji,
      box: 1,
      nextReview: DateTime.utc(2026, 11, 5),
      streak: 0,
    );
  }
}

LessonStudySession _kanjiSession({_FakeProgressService? service, _FakeKanjiService? kanjiService}) =>
    LessonStudySession(
      detail: _detail(kanjis: 2),
      service: service ?? _FakeProgressService(),
      kanjiService: kanjiService ?? _FakeKanjiService(),
    );

class _LoadedLessons extends LessonProvider {
  @override
  ViewState<LessonDetail> detailOf(String id) => ViewState.data(_detail(videos: false));
}

void main() {
  testWidgets('mở thẳng phiên học rồi đóng thì về đúng trang bài học', (tester) async {
    final router = GoRouter(initialLocation: '/lessons/l1/study', routes: [
      GoRoute(path: '/lessons/:id/study', builder: (_, state) => const LessonStudyScreen(lessonId: 'l1')),
      GoRoute(path: '/lessons/:id', builder: (_, state) => Text('Bài ${state.pathParameters['id']}')),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<LessonProvider>(create: (_) => _LoadedLessons()),
        ChangeNotifierProvider(create: (_) => LessonProgressProvider()),
        ChangeNotifierProvider(create: (_) => StreakProvider()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pump();
    expect(router.canPop(), isFalse);
    await tester.tap(find.byTooltip('Rời bài học'));
    await tester.pumpAndSettle();
    expect(find.text('Bài l1'), findsOneWidget);
  });

  group('lộ trình học', () {
    test('bài có chữ Hán thì có bước Chữ Hán ngay sau từ vựng', () {
      final kinds = buildStudySteps(_detail(kanjis: 2)).map((step) => step.kind).toList();
      expect(kinds, [
        StudyStepKind.intro,
        StudyStepKind.video,
        StudyStepKind.video,
        StudyStepKind.dialogue,
        StudyStepKind.vocabulary,
        StudyStepKind.kanji,
        StudyStepKind.quiz,
        StudyStepKind.finish,
      ]);
    });

    test('đi từ mở đầu, từng cảnh video, hội thoại, từ vựng, kiểm tra tới hoàn thành', () {
      final kinds = buildStudySteps(_detail()).map((step) => step.kind).toList();
      expect(kinds, [
        StudyStepKind.intro,
        StudyStepKind.video,
        StudyStepKind.video,
        StudyStepKind.dialogue,
        StudyStepKind.vocabulary,
        StudyStepKind.quiz,
        StudyStepKind.finish,
      ]);
      expect(buildStudySteps(_detail())[2].title, 'Cảnh 2: Làm quen');
    });

    test('ba cảnh đánh số "Cảnh 1–3", video ôn tập mang tên riêng chứ không thành "Cảnh 4"', () {
      final detail = LessonDetail.fromJson({
        '_id': 'l2',
        'title': 'Tình huống: Hỏi đường',
        'level': 'N5',
        'videos': [
          {'title': 'Hãy đi thẳng đường này', 'url': '/s1.mp4', 'kind': 'scene'},
          {'title': '〇〇 ở đâu ạ?', 'url': '/s2.mp4', 'kind': 'scene'},
          {'title': 'Tôi đang ở gần 〇〇', 'url': '/s3.mp4'},
          {'title': 'Ôn tập', 'url': '/review.mp4', 'kind': 'review'},
        ],
      });

      final titles = buildStudySteps(detail)
          .where((step) => step.kind == StudyStepKind.video)
          .map((step) => step.title);
      expect(titles, [
        'Cảnh 1: Hãy đi thẳng đường này',
        'Cảnh 2: 〇〇 ở đâu ạ?',
        'Cảnh 3: Tôi đang ở gần 〇〇',
        'Ôn tập',
      ]);
    });

    test('bài có video mà không có hội thoại soạn sẵn thì đi thẳng từ video sang từ vựng', () {
      final kinds = buildStudySteps(_detail(dialogue: false)).map((step) => step.kind).toList();
      expect(kinds, [
        StudyStepKind.intro,
        StudyStepKind.video,
        StudyStepKind.video,
        StudyStepKind.vocabulary,
        StudyStepKind.quiz,
        StudyStepKind.finish,
      ]);
    });

    test('chỉ gồm phần bài có: không video, không hội thoại, quá ít từ thì không kiểm tra', () {
      final kinds = buildStudySteps(_detail(videos: false, dialogue: false, words: 3)).map((s) => s.kind);
      expect(kinds, [StudyStepKind.intro, StudyStepKind.vocabulary, StudyStepKind.finish]);
    });

    test('tên bài bỏ tiền tố tình huống, thời lượng ước lượng hợp lý', () {
      expect(_detail().lesson.displayTitle, 'Tự giới thiệu');
      expect(estimateStudyMinutes(_detail()), inInclusiveRange(4, 10));
    });
  });

  group('kiểm tra nhanh', () {
    test('mỗi câu bốn đáp án khác nhau, đúng một đáp án là nghĩa của từ', () {
      final quiz = buildQuickQuiz(_detail().words);
      expect(quiz, hasLength(5));
      for (final question in quiz) {
        expect(question.choices.toSet(), hasLength(4));
        expect(question.choices[question.correctIndex], question.word.meaning);
      }
      // Vị trí đáp án đúng xoay vòng, không luôn ở một chỗ.
      expect(quiz.map((q) => q.correctIndex).toSet().length, greaterThan(1));
    });

    test('tất định và không dựng khi bài có dưới bốn từ', () {
      final words = _detail().words;
      expect(buildQuickQuiz(words).map((q) => q.choices.join()), buildQuickQuiz(words).map((q) => q.choices.join()));
      expect(buildQuickQuiz(words.take(3).toList()), isEmpty);
    });
  });

  group('phiên học', () {
    test('mở bài nạp những từ đã nhớ từ trước', () async {
      final session = LessonStudySession(detail: _detail(), service: _FakeProgressService(learned: ['w1']));
      await session.start();
      expect(session.isLearned(session.detail.words[0]), isTrue);
      expect(session.learnedCount, 1);
    });

    test('bấm "Đã nhớ" lưu đúng một lần kể cả bấm đôi', () async {
      final service = _FakeProgressService();
      final session = LessonStudySession(detail: _detail(), service: service);
      final word = session.detail.words[1];

      await Future.wait([session.markLearned(word), session.markLearned(word)]);

      expect(service.updated, ['w2']);
      expect(session.isLearned(word), isTrue);
    });

    test('lưu từ thất bại thì báo và cho bấm lại', () async {
      final service = _FakeProgressService()..failUpdates = true;
      final session = LessonStudySession(detail: _detail(), service: service);
      final word = session.detail.words[0];

      await session.markLearned(word);

      expect(session.isLearned(word), isFalse);
      expect(session.consumeMessage(), contains('名前'));
      expect(session.consumeMessage(), isNull);
    });

    test('bỏ đánh dấu gửi completed=false và gỡ từ khỏi danh sách đã nhớ', () async {
      final service = _FakeProgressService(learned: ['w1']);
      final session = LessonStudySession(detail: _detail(), service: service);
      await session.start();
      final word = session.detail.words[0];

      await session.unmarkLearned(word);

      expect(service.unmarked, ['w1']);
      expect(session.isLearned(word), isFalse);
      expect(session.learnedCount, 0);
    });

    test('mở bài nạp cả những chữ Hán đã nhớ', () async {
      final session = _kanjiSession(service: _FakeProgressService(learnedKanji: ['k2']));
      await session.start();

      expect(session.isKanjiLearned(session.detail.kanjis[1]), isTrue);
      expect(session.isKanjiLearned(session.detail.kanjis[0]), isFalse);
      expect(session.learnedKanjiCount, 1);
    });

    test('"Đã nhớ" ở thẻ chữ Hán lưu tiến độ loại kanji, bấm đôi vẫn một lần', () async {
      final service = _FakeProgressService();
      final session = _kanjiSession(service: service);
      final kanji = session.detail.kanjis[0];

      await Future.wait([session.markKanjiLearned(kanji), session.markKanjiLearned(kanji)]);

      expect(service.updated, ['k1']);
      expect(service.itemTypes, ['kanji']);
      expect(session.isKanjiLearned(kanji), isTrue);
      expect(session.learnedCount, 0, reason: 'chữ Hán không tính vào số từ đã nhớ');
    });

    test('lưu chữ Hán thất bại thì báo đúng chữ; bỏ đánh dấu gửi completed=false', () async {
      final service = _FakeProgressService(learnedKanji: ['k2'])..failUpdates = true;
      final session = _kanjiSession(service: service);
      await session.start();

      await session.markKanjiLearned(session.detail.kanjis[0]);
      expect(session.isKanjiLearned(session.detail.kanjis[0]), isFalse);
      expect(session.consumeMessage(), contains('学'));

      service.failUpdates = false;
      await session.unmarkKanjiLearned(session.detail.kanjis[1]);
      expect(service.unmarked, ['k2']);
      expect(session.learnedKanjiCount, 0);
    });

    test('thêm vào ôn tập chỉ gửi chữ đã nhớ, mỗi chữ một lần', () async {
      final kanjiService = _FakeKanjiService();
      final session = _kanjiSession(kanjiService: kanjiService);
      await session.markKanjiLearned(session.detail.kanjis[0]);
      expect(session.kanjiPendingReview, 1);

      await session.addLearnedKanjiToReview();
      await session.addLearnedKanjiToReview();

      expect(kanjiService.added, ['k1']);
      expect(session.kanjiPendingReview, 0);
      expect(session.kanjiAddedToReview, 1);
      expect(session.consumeMessage(), contains('1 chữ'));
    });

    test('thêm vào ôn tập lỗi thì báo, chữ lỗi còn chờ để bấm lại', () async {
      final kanjiService = _FakeKanjiService()..failing.add('k2');
      final session = _kanjiSession(kanjiService: kanjiService);
      for (final kanji in session.detail.kanjis) {
        await session.markKanjiLearned(kanji);
      }

      await session.addLearnedKanjiToReview();
      expect(kanjiService.added, ['k1']);
      expect(session.kanjiPendingReview, 1);
      expect(session.consumeMessage(), contains('生'));

      kanjiService.failing.clear();
      await session.addLearnedKanjiToReview();
      expect(kanjiService.added, ['k1', 'k2'], reason: 'lần sau chỉ gửi chữ còn thiếu');
      expect(session.kanjiPendingReview, 0);
    });

    test('bước kiểm tra chỉ cho đi tiếp khi đã trả lời hết', () async {
      final session = LessonStudySession(detail: _detail(), service: _FakeProgressService(), initialStep: 5);
      expect(session.step.kind, StudyStepKind.quiz);
      expect(session.canContinue, isFalse);

      for (var q = 0; q < session.quiz.length; q++) {
        session.answer(q, session.quiz[q].correctIndex);
      }
      session.answer(0, 3); // Trả lời lại không đổi câu đã chọn.

      expect(session.canContinue, isTrue);
      expect(session.correctAnswers, session.quiz.length);
    });

    test('tới bước cuối thì lưu hoàn thành bài, lỗi thì thử lại được', () async {
      final service = _FakeProgressService()..failComplete = true;
      final session = LessonStudySession(detail: _detail(videos: false, dialogue: false, words: 3), service: service, initialStep: 1);

      await session.next();
      expect(session.isFinished, isTrue);
      expect(session.completion, isA<ViewFailure<LessonProgress>>());

      service.failComplete = false;
      await session.complete();
      expect(session.completion.valueOrNull?.isCompleted, isTrue);
      expect(service.completions, 2);
    });

    test('mở thẳng một bước không vượt quá bước cuối cùng có nội dung', () {
      final session = LessonStudySession(detail: _detail(), service: _FakeProgressService(), initialStep: 99);
      expect(session.step.kind, StudyStepKind.quiz);
    });
  });

  group('giao diện', () {
    Widget host(Widget child) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)));

    testWidgets('chip video đếm cảnh riêng, video ôn tập không tính là một cảnh', (tester) async {
      final detail = LessonDetail.fromJson({
        '_id': 'l3',
        'title': 'Bài',
        'level': 'N5',
        'videos': [
          for (var i = 1; i <= 3; i++) {'title': 'Cảnh $i', 'url': '/s$i.mp4'},
          {'title': 'Ôn tập', 'url': '/review.mp4', 'kind': 'review'},
        ],
      });
      await tester.pumpWidget(host(LessonContentChips(detail: detail)));
      expect(find.text('3 cảnh video + ôn tập'), findsOneWidget);
    });

    testWidgets('chip nội dung không hiện loại bài không có', (tester) async {
      await tester.pumpWidget(host(LessonContentChips(detail: _detail())));
      expect(find.text('2 cảnh video'), findsOneWidget);
      expect(find.text('6 từ vựng'), findsOneWidget);
      expect(find.textContaining('chữ Hán'), findsNothing);
      expect(find.textContaining('ngữ pháp'), findsNothing);
    });

    testWidgets('lộ trình liệt kê đủ bước và mở đúng bước được chạm', (tester) async {
      int? opened;
      await tester.pumpWidget(host(LessonRoadmap(
        detail: _detail(),
        progress: _progress(learned: ['w1', 'w2']),
        onOpenStep: (step) => opened = step,
      )));

      expect(find.text('Cảnh 1: Chào buổi sáng'), findsOneWidget);
      expect(find.text('2/6 từ đã nhớ'), findsOneWidget);
      await tester.tap(find.text('Hội thoại'));
      expect(opened, 3);
    });

    testWidgets('thẻ từ ẩn nghĩa cho tới khi lật, "Đã nhớ" chuyển sang từ kế', (tester) async {
      final learned = <String>{};
      final words = _detail().words;
      await tester.pumpWidget(host(StatefulBuilder(
        builder: (context, setState) => StudyVocabularyStep(
          words: words,
          isLearned: (word) => learned.contains(word.id),
          isSaving: (_) => false,
          onMarkLearned: (word) async => setState(() => learned.add(word.id)),
          onUnmarkLearned: (_) async {},
        ),
      )));

      expect(find.text('tên'), findsNothing);
      await tester.tap(find.text('名前'));
      await tester.pumpAndSettle();
      expect(find.text('tên'), findsOneWidget);

      await tester.tap(find.text('Đã nhớ'));
      await tester.pumpAndSettle();
      expect(learned, {'w1'});
      expect(find.text('Từ 2/6'), findsOneWidget);
    });

    testWidgets('thanh tiến độ chạy theo từ đang xem, ô của từ đã nhớ tô xanh', (tester) async {
      final learned = {'w2'};
      final words = _detail().words;
      await tester.pumpWidget(host(StudyVocabularyStep(
        words: words,
        isLearned: (word) => learned.contains(word.id),
        isSaving: (_) => false,
        onMarkLearned: (word) async {},
        onUnmarkLearned: (_) async {},
      )));

      Color? segment(int index) =>
          (tester.widget<AnimatedContainer>(find.byKey(ValueKey('card-progress-$index'))).decoration as BoxDecoration?)
              ?.color;

      // Tới từ cuối cùng (6/6).
      for (var i = 0; i < words.length - 1; i++) {
        await tester.tap(find.byTooltip('Từ sau'));
        await tester.pumpAndSettle();
      }

      const colors = AppThemeColors.light;
      expect(find.text('Từ 6/6'), findsOneWidget);
      expect(segment(0), colors.faint, reason: 'đã lướt qua nhưng chưa nhớ');
      expect(segment(1), AppColors.progress, reason: 'từ đã nhớ');
      expect(segment(5), colors.sand, reason: 'từ đang xem tô màu cát');

      await tester.tap(find.byTooltip('Từ trước'));
      await tester.pumpAndSettle();
      expect(segment(5), colors.border, reason: 'lùi lại thì thanh lùi theo');
      expect(segment(4), colors.sand);
    });

    testWidgets('bấm nhầm "Đã nhớ" thì hoàn tác ngay trên thông báo, hoặc quay lại bỏ đánh dấu', (tester) async {
      final learned = <String>{};
      final words = _detail().words;
      await tester.pumpWidget(host(StatefulBuilder(
        builder: (context, setState) => StudyVocabularyStep(
          words: words,
          isLearned: (word) => learned.contains(word.id),
          isSaving: (_) => false,
          onMarkLearned: (word) async => setState(() => learned.add(word.id)),
          onUnmarkLearned: (word) async => setState(() => learned.remove(word.id)),
        ),
      )));

      await tester.tap(find.text('Đã nhớ'));
      await tester.pumpAndSettle();
      expect(learned, {'w1'});
      expect(find.text('Từ 2/6'), findsOneWidget);

      await tester.tap(find.text('Hoàn tác'));
      await tester.pumpAndSettle();
      expect(learned, isEmpty, reason: 'hoàn tác gỡ dấu đã nhớ');
      expect(find.text('Từ 1/6'), findsOneWidget, reason: 'và đưa về đúng từ vừa bấm nhầm');

      await tester.tap(find.text('Đã nhớ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Từ trước'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bỏ đánh dấu đã nhớ'));
      await tester.pumpAndSettle();
      expect(learned, isEmpty);
      expect(find.text('Đã nhớ'), findsOneWidget, reason: 'nút trở lại thành "Đã nhớ"');
    });

    testWidgets('thẻ chữ Hán ẩn âm và nghĩa cho tới khi lật, "Đã nhớ" chuyển sang chữ kế', (tester) async {
      final learned = <String>{};
      final kanjis = _detail(kanjis: 2).kanjis;
      await tester.pumpWidget(host(StatefulBuilder(
        builder: (context, setState) => StudyKanjiStep(
          kanjis: kanjis,
          isLearned: (kanji) => learned.contains(kanji.id),
          isSaving: (_) => false,
          onMarkLearned: (kanji) async => setState(() => learned.add(kanji.id)),
          onUnmarkLearned: (_) async {},
        ),
      )));

      expect(find.text('Chữ 1/2'), findsOneWidget);
      expect(find.text('Học, học tập'), findsNothing);
      await tester.tap(find.text('学'));
      await tester.pumpAndSettle();
      expect(find.text('Học, học tập'), findsOneWidget);
      expect(find.text('HỌC'), findsOneWidget);

      await tester.tap(find.text('Đã nhớ'));
      await tester.pumpAndSettle();
      expect(learned, {'k1'});
      expect(find.text('Chữ 2/2'), findsOneWidget);
    });

    testWidgets('lời mời thêm vào ôn tập theo số chữ đã nhớ', (tester) async {
      var taps = 0;
      Future<void> pump({required int pending, required int added}) => tester.pumpWidget(host(StudyKanjiReviewOffer(
            pending: pending,
            added: added,
            busy: false,
            onAdd: () async => taps++,
          )));

      await pump(pending: 0, added: 0);
      expect(find.textContaining('Thêm'), findsNothing, reason: 'chưa nhớ chữ nào thì chưa có gì để thêm');
      expect(find.textContaining('Đã nhớ'), findsOneWidget, reason: 'chỉ dẫn cách để thêm');

      await pump(pending: 2, added: 0);
      await tester.tap(find.text('Thêm 2 chữ đã nhớ vào ôn tập'));
      expect(taps, 1);

      await pump(pending: 0, added: 2);
      expect(find.text('Đã thêm 2 chữ vào lịch ôn tập'), findsOneWidget);
    });

    testWidgets('lộ trình đếm chữ Hán đã nhớ, màn kết thúc có số chữ Hán', (tester) async {
      await tester.pumpWidget(host(LessonRoadmap(
        detail: _detail(kanjis: 2),
        progress: _progress(learnedKanji: ['k1']),
        onOpenStep: (_) {},
      )));
      expect(find.text('1/2 chữ đã nhớ'), findsOneWidget);

      await tester.pumpWidget(host(StudyFinishStep(
        completion: ViewState.data(_progress(completed: true)),
        xpEarned: 10,
        learnedWords: 3,
        totalWords: 6,
        learnedKanji: 1,
        totalKanji: 2,
        quizCorrect: 0,
        quizTotal: 0,
        onRetry: () {},
        onExercises: () {},
        onDone: () {},
      )));
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('chữ Hán đã nhớ'), findsOneWidget);
    });

    testWidgets('chọn đáp án là biết ngay đúng hay sai', (tester) async {
      final quiz = buildQuickQuiz(_detail().words);
      final answers = <int, int>{};
      await tester.pumpWidget(host(StatefulBuilder(
        builder: (context, setState) => StudyQuizStep(
          questions: quiz.take(1).toList(),
          answerOf: (q) => answers[q],
          onAnswer: (q, choice) => setState(() => answers[q] = choice),
        ),
      )));

      final wrong = (quiz.first.correctIndex + 1) % 4;
      await tester.tap(find.text(quiz.first.choices[wrong]));
      await tester.pump();
      expect(find.textContaining('Chưa đúng'), findsOneWidget);
    });
  });
}
