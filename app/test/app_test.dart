import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/app_scope.dart';
import 'package:lexiflow/glossed_text.dart';
import 'package:lexiflow/main.dart';
import 'package:lexiflow/models.dart';
import 'package:lexiflow/open_test.dart';
import 'package:lexiflow/screens/flashcard_screen.dart';
import 'package:lexiflow/settings.dart';
import 'package:lexiflow/speech.dart';
import 'package:lexiflow/stats.dart';
import 'package:lexiflow/storage.dart';
import 'package:lexiflow/study_set_store.dart';
import 'package:lexiflow/test_sentence.dart';
import 'package:lexiflow/widgets.dart';
import 'package:lexiflow/yds_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sample_sets.dart';

/// The text of a span with the words in its boxes.
String? _plain(InlineSpan? span) => switch (span) {
  TextSpan(:final text, :final children) => (text ?? '') + (children ?? []).map(_plain).join(),
  WidgetSpan(:final child) => _plain(_textIn(child)?.textSpan),
  _ => null,
};

Text? _textIn(Widget widget) => switch (widget) {
  Text() => widget,
  Semantics(:final child?) ||
  ExcludeSemantics(:final child?) ||
  GestureDetector(:final child?) => _textIn(child),
  _ => null,
};

void main() {
  late Directory directory;
  late StudySetStore store;
  late StudyStats stats;
  late AppSettings settings;
  late OpenTest openTest;
  final ydsWords = File('assets/yds_words.json').readAsStringSync();

  setUp(() => directory = Directory.systemTemp.createTempSync('lexiflow_app_test'));
  tearDown(() => directory.deleteSync(recursive: true));

  Future<void> start(
    WidgetTester tester, {
    List<StudySet>? sets,
    Size size = const Size(390, 844),
    double textScale = 1,
    bool reopen = false,
    DateTime Function()? clock,
  }) async {
    if (sets != null) SetStorage(directory).save(sets);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    if (reopen) {
      await tester.pumpWidget(const SizedBox());
    } else {
      SharedPreferences.setMockInitialValues({});
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    stats = StudyStats(prefs, clock: clock);
    settings = AppSettings(prefs)..language = AppLanguage.turkish;
    openTest = OpenTest(prefs);
    store = StudySetStore(SetStorage(directory));
    await tester.pumpWidget(
      AppScope(
        store: store,
        stats: stats,
        settings: settings,
        openTest: openTest,
        speech: Speech(settings),
        catalog: parseYdsCatalog(ydsWords),
        testSentences: parseTestSentences(ydsWords),
        child: const LexiFlowApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text).hitTestable().last;
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens today's words from inside a set.
  Future<void> studyToday(WidgetTester tester) async {
    await tester.tap(find.textContaining('Bugünün kelimeleri').hitTestable());
    await tester.pumpAndSettle();
  }

  testWidgets('studying a card updates the review and the progress', (tester) async {
    await start(tester, sets: makeSampleSets());
    expect(find.textContaining('Bugünün tekrarı'), findsNothing);
    await tap(tester, 'YDS Essential Vocabulary');
    await studyToday(tester);
    expect(find.text('1 / 5'), findsOneWidget);
    await tester.tap(find.byTooltip('Bilmiyorum'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Biliyorum'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 5'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Bugünün tekrarı: 1 kelime'), findsOneWidget);
    await tap(tester, 'İlerleme');
    expect(find.text('bugün doğru'), findsOneWidget);
    expect(store.allWords.where((w) => w.masteryLevel == 1), hasLength(1));
  });

  List<Word> newWords(String prefix, int count) => [
    for (var i = 1; i <= count; i++) Word(word: '$prefix$i', meaning: 'anlam $prefix$i'),
  ];

  Future<void> answerCards(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.tap(find.byTooltip('Biliyorum'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }

  const limitReached = 'Bugünün yeni kelimeleri bitti';

  testWidgets('two sets share the daily limit, and more words can be taken', (tester) async {
    await start(
      tester,
      sets: [
        StudySet(title: 'Birinci', cards: newWords('a', 3)),
        StudySet(title: 'İkinci', cards: newWords('b', 9)),
      ],
    );
    await tap(tester, 'Birinci');
    await studyToday(tester);
    expect(find.text('1 / 3'), findsOneWidget);
    await answerCards(tester, 3);
    expect(find.text(limitReached), findsNothing);
    await tap(tester, 'Tamam');
    await goBack(tester);
    await tap(tester, 'İkinci');
    await studyToday(tester);
    expect(find.text('1 / 2'), findsOneWidget);
    // A missed word counts once, although it comes back.
    await tester.tap(find.byTooltip('Bilmiyorum'));
    await tester.pumpAndSettle();
    await answerCards(tester, 2);
    expect(stats.newWordsToday, 5);
    expect(find.text(limitReached), findsOneWidget);
    await tap(tester, '5 kelime daha');
    expect(find.text('1 / 5'), findsOneWidget);
    await answerCards(tester, 5);
    expect(stats.newWordsToday, 10);
    expect(find.text(limitReached), findsOneWidget);
    await tap(tester, '2 kelime daha');
    await answerCards(tester, 2);
    expect(find.textContaining('Bugünlük bu kadar!'), findsOneWidget);
    expect(find.textContaining('kelime daha'), findsNothing);
  });

  testWidgets('the count, the extra words and the setting survive closing the app until the next day', (
    tester,
  ) async {
    var now = DateTime(2027, 3, 1, 22);
    await start(
      tester,
      sets: [StudySet(title: 'Set', cards: newWords('a', 30))],
      clock: () => now,
    );
    await tap(tester, 'Set');
    await studyToday(tester);
    await answerCards(tester, 5);
    await tap(tester, '5 kelime daha');
    await answerCards(tester, 1);

    await start(tester, reopen: true, clock: () => now);
    expect((stats.newWordsToday, settings.dailyNewWords), (6, 5));
    await tap(tester, 'Set');
    await studyToday(tester);
    expect(find.text('1 / 4'), findsOneWidget);
    await answerCards(tester, 4);
    expect(find.text(limitReached), findsOneWidget);
    await tap(tester, 'Tamam');
    await goBack(tester);
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    await tap(tester, '20 kelime');

    await start(tester, reopen: true, clock: () => now);
    expect((stats.newWordsToday, settings.dailyNewWords), (10, 20));
    await tap(tester, 'Set');
    await studyToday(tester);
    expect(find.text('1 / 10'), findsOneWidget);
    await goBack(tester);
    await goBack(tester);

    settings.dailyNewWords = 5;
    now = DateTime(2027, 3, 2, 8);
    await start(tester, reopen: true, clock: () => now);
    expect((stats.newWordsToday, stats.streak), (0, 1));
    await tap(tester, 'Set');
    await studyToday(tester);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(store.allWords.where((w) => w.masteryLevel == 1), hasLength(10));
  });

  testWidgets('the setting changes the limit at once, and reviews are never held back', (tester) async {
    final past = DateTime.now().subtract(const Duration(days: 1));
    await start(
      tester,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            ...newWords('a', 15),
            for (var i = 0; i < 8; i++)
              Word(word: 'r$i', meaning: 'tekrar', masteryLevel: 1, nextReviewDate: past),
          ],
        ),
      ],
    );
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    await tap(tester, '10 kelime');
    await goBack(tester);
    await tap(tester, 'Set');
    await studyToday(tester);
    expect(find.text('1 / 18'), findsOneWidget);
    await answerCards(tester, 8);
    expect(stats.newWordsToday, 0);
    await answerCards(tester, 10);
    expect(stats.newWordsToday, 10);
    expect(find.text(limitReached), findsOneWidget);
  });

  testWidgets('the whole set is studied without the limit, and its new words count for the day', (
    tester,
  ) async {
    final later = DateTime.now().add(const Duration(days: 5));
    Word waiting(String name) =>
        Word(word: name, meaning: 'bekleyen', masteryLevel: 2, isKnown: true, nextReviewDate: later);
    await start(
      tester,
      sets: [
        StudySet(title: 'Birinci', cards: [waiting('w1'), waiting('w2'), ...newWords('a', 18)]),
        StudySet(title: 'İkinci', cards: newWords('b', 3)),
      ],
    );
    await tap(tester, 'Birinci');
    expect(find.text('Bugünün kelimeleri (5)'), findsOneWidget);
    await tap(tester, 'Bütün set (20)');
    expect(find.text('1 / 20'), findsOneWidget);
    // Studied words come first: one is missed, the other is known too early to move up.
    await tester.tap(find.byTooltip('Bilmiyorum'));
    await tester.pumpAndSettle();
    await answerCards(tester, 1);
    expect(stats.newWordsToday, 0);
    final levels = {for (final w in store.allWords.take(2)) w.masteryLevel: w.nextReviewDate};
    expect(levels.keys.toSet(), {0, 2});
    expect(levels[2]!.difference(later).inSeconds, 0);
    await answerCards(tester, 18);
    expect(stats.newWordsToday, 18);
    // The missed word comes back before the end.
    expect(find.text('1 / 1'), findsOneWidget);
    await answerCards(tester, 1);
    expect(find.text('Bütün seti çalıştın!'), findsOneWidget);
    expect(find.textContaining('kelime daha'), findsNothing);
    await tap(tester, 'Tamam');
    expect(find.text('Bugünün kelimeleri (0)'), findsOneWidget);
    await goBack(tester);
    await tap(tester, 'İkinci');
    expect(find.text('Bütün set (3)'), findsOneWidget);
    await tap(tester, 'Bugünün kelimeleri (0)');
    expect(find.text(limitReached), findsOneWidget);
    expect(find.text('3 kelime daha'), findsOneWidget);
  });

  testWidgets('an empty set can be opened without studying anything', (tester) async {
    await start(
      tester,
      sets: [StudySet(title: 'Boş', cards: const [])],
    );
    await tap(tester, 'Boş');
    await tap(tester, 'Bütün set (0)');
    expect(find.text('Bütün set (0)').hitTestable(), findsOneWidget);
    await tap(tester, 'Bugünün kelimeleri (0)');
    expect(find.textContaining('Bugünlük bu kadar!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the end of the daily limit fits a small phone with large text', (tester) async {
    await start(
      tester,
      sets: [StudySet(title: 'Set', cards: newWords('a', 9))],
      size: const Size(320, 568),
      textScale: 1.6,
    );
    for (var i = 0; i < 5; i++) {
      stats.logNewWord();
    }
    await tester.pumpAndSettle();
    await tap(tester, 'Set');
    await studyToday(tester);
    expect(find.text(limitReached), findsOneWidget);
    await tap(tester, '5 kelime daha');
    expect(find.text('1 / 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a test can be finished from inside a set', (tester) async {
    await start(tester, sets: makeSampleSets());
    await tap(tester, 'YDS Phrasal Verbs & Prepositions');
    await tap(tester, 'Test');
    expect(find.text('YDS Phrasal Verbs & Prepositions'), findsOneWidget);
    await tap(tester, 'Testi Başlat');
    for (var i = 1; i <= 5; i++) {
      expect(find.text('Soru $i / 5'), findsOneWidget);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      await tap(tester, i < 5 ? 'Devam Et' : 'Sonuçları Gör');
    }
    expect(find.text('Test Tamamlandı!'), findsOneWidget);
    expect(store.allWords.where((w) => w.masteryLevel == 1 || w.wrongCount == 1), hasLength(5));
    expect(stats.newWordsToday, 0);
  });

  testWidgets('synonyms and the phrase are on the back of the card, and only when they exist', (
    tester,
  ) async {
    await start(
      tester,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            Word(
              word: 'impact',
              meaning: 'etki',
              synonyms: ['effect', ' '],
              collocation: 'have an impact on',
            ),
            Word(word: 'keep', meaning: 'saklamak', synonyms: [' '], collocation: ''),
          ],
        ),
      ],
    );
    await tap(tester, 'Set');
    await studyToday(tester);
    expect(find.textContaining('Eş anlamlı'), findsNothing);
    // The cards come in a random order.
    for (var i = 0; i < 2; i++) {
      if (find.text('impact').evaluate().isNotEmpty) {
        await tap(tester, 'impact');
        expect(find.text('Eş anlamlı: effect\nKalıp: have an impact on'), findsOneWidget);
      } else {
        await tap(tester, 'keep');
        expect(find.text('saklamak'), findsOneWidget);
        expect(find.textContaining('Eş anlamlı'), findsNothing);
        expect(find.textContaining('Kalıp'), findsNothing);
      }
      await tester.tap(find.byTooltip('Biliyorum'));
      await tester.pumpAndSettle();
    }
    expect(store.allWords.every((w) => w.isStudied), isTrue);
  });

  for (final hasDetails in [true, false]) {
    testWidgets('the test explanation ${hasDetails ? 'shows' : 'leaves out'} synonyms and the phrase', (
      tester,
    ) async {
      await start(
        tester,
        sets: [
          StudySet(
            title: 'Set',
            cards: [
              Word(
                word: 'impact',
                meaning: 'etki',
                synonyms: hasDetails ? ['effect'] : [],
                collocation: hasDetails ? 'have an impact on' : null,
              ),
            ],
          ),
        ],
      );
      await tap(tester, 'Set');
      await tap(tester, 'Test');
      await tap(tester, 'Testi Başlat');
      expect(find.textContaining('Kalıp'), findsNothing);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      expect(find.text('impact: etki'), findsOneWidget);
      expect(
        find.text('Eş anlamlı: effect\nKalıp: have an impact on'),
        hasDetails ? findsOneWidget : findsNothing,
      );
      expect(find.textContaining('Eş anlamlı'), hasDetails ? findsOneWidget : findsNothing);
      expect(find.textContaining('Kalıp'), hasDetails ? findsOneWidget : findsNothing);
    });
  }

  /// Answers the synonym question on screen, or the one that asks for the word by its meaning.
  Future<void> answerQuestion(WidgetTester tester, {required bool right}) async {
    final options = find.byWidgetPredicate(
      (w) => w is CircleAvatar && w.child is Text && 'ABCD'.contains((w.child! as Text).data!),
    );
    expect(options, findsNWidgets(4));
    final prompt = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? t.textSpan!.toPlainText())
        .join(' ');
    final word = store.allWords.singleWhere(
      (w) => prompt.contains('"${w.word}"') || prompt.contains('"${w.meaning}"'),
    );
    final answers = {word.word.toLowerCase(), ...word.synonyms};
    final texts = [
      for (final tile in tester.widgetList<ListTile>(
        find.ancestor(of: options, matching: find.byType(ListTile)),
      ))
        (tile.title! as Text).data!,
    ];
    await tester.tap(find.text(texts.firstWhere((t) => answers.contains(t) == right)));
    await tester.pumpAndSettle();
  }

  testWidgets('a test continues after closing the app, and is gone once finished', (tester) async {
    await start(tester, sets: makeSampleSets());
    await tap(tester, 'Test');
    expect(find.textContaining('Devam et'), findsNothing);
    expect(find.text('Boşluk Doldurma'), findsOneWidget);
    expect(find.text('Anlam'), findsNothing);
    await tap(tester, 'Eş Anlam');
    await tap(tester, 'Testi Başlat');
    await answerQuestion(tester, right: true);
    await tap(tester, 'Devam Et');
    await answerQuestion(tester, right: false);
    await tap(tester, 'Devam Et');
    final third = tester.widget<Text>(find.textContaining('kelimesinin')).textSpan!.toPlainText();

    await start(tester, reopen: true);
    await tap(tester, 'Test');
    expect(find.text('Devam et: Soru 3 / 10'), findsOneWidget);
    expect(find.text('Eş Anlam • 1 doğru, 1 yanlış'), findsOneWidget);
    await tap(tester, 'Devam et: Soru 3 / 10');
    expect(find.text('Soru 3 / 10'), findsOneWidget);
    expect(find.text('Skor: 1'), findsOneWidget);
    expect(find.text(third, findRichText: true), findsOneWidget);
    for (var i = 3; i <= 10; i++) {
      await answerQuestion(tester, right: true);
      if (i < 10) await tap(tester, 'Devam Et');
    }

    // Left before the results: they can still be opened, once.
    await start(tester, reopen: true);
    await tap(tester, 'Test');
    await tap(tester, 'Son testin sonuçlarını gör');
    expect(find.text('10 soruda 9 doğru • 1 yanlış'), findsOneWidget);
    expect(find.text('Yanlış Yapılan Kelimeler (1)'), findsOneWidget);
    await tap(tester, 'Tamamla');
    expect(find.text('Testi Başlat'), findsOneWidget);
    expect(find.textContaining('Son testin'), findsNothing);
    expect(find.textContaining('Devam et'), findsNothing);
  });

  testWidgets('answered questions can be looked at again without changing anything', (tester) async {
    // Tall enough to show all options together with the explanation.
    const size = Size(390, 1600);
    await start(tester, sets: makeSampleSets(), size: size);
    await tap(tester, 'Test');
    await tap(tester, 'Eş Anlam');
    await tap(tester, 'Testi Başlat');

    // The option tiles with their text, letter order and right or wrong mark.
    List<String> options() => [
      for (final tile in tester.widgetList<ListTile>(
        find.ancestor(of: find.byType(CircleAvatar), matching: find.byType(ListTile)),
      ))
        '${(tile.title! as Text).data} ${(tile.trailing as Icon?)?.semanticLabel}',
    ];
    List<Object> progress() => [
      for (final w in store.allWords) '${w.id} ${w.masteryLevel} ${w.wrongCount} ${w.nextReviewDate}',
      for (final t in stats.accuracyByType) '${t.right} / ${t.total}',
      stats.correctToday,
    ];

    expect(find.text('Önceki'), findsNothing);
    expect(find.text('Devam Et'), findsNothing);
    await answerQuestion(tester, right: false);
    final first = options();
    expect(first.where((o) => o.endsWith('Yanlış')), hasLength(1));
    expect(find.text('Önceki'), findsNothing);
    await tap(tester, 'Devam Et');
    expect(find.text('Önceki'), findsOneWidget);
    expect(find.text('Devam Et'), findsNothing);
    await answerQuestion(tester, right: true);
    final second = options();
    await tap(tester, 'Devam Et');
    final before = progress();

    await tap(tester, 'Önceki');
    expect(find.text('Soru 2 / 10'), findsOneWidget);
    expect(options(), second);
    await tap(tester, 'Önceki');
    expect(find.text('Soru 1 / 10'), findsOneWidget);
    expect(options(), first);
    expect(find.textContaining('Yanlış Cevap'), findsOneWidget);
    expect(find.text('Önceki'), findsNothing);
    await tester.tap(find.text('A'));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(options(), first);
    expect(find.text('Skor: 1'), findsOneWidget);
    expect(progress(), before);
    await tap(tester, 'Devam Et');
    expect(find.text('Soru 3 / 10'), findsOneWidget);

    await start(tester, reopen: true, size: size);
    await tap(tester, 'Test');
    await tap(tester, 'Devam et: Soru 3 / 10');
    await tap(tester, 'Önceki');
    await tap(tester, 'Önceki');
    expect(options(), first);
    await tap(tester, 'Devam Et');
    for (var i = 3; i <= 10; i++) {
      await answerQuestion(tester, right: true);
      if (i < 10) await tap(tester, 'Devam Et');
    }
    await tap(tester, 'Önceki');
    expect(find.text('Soru 9 / 10'), findsOneWidget);
    await tap(tester, 'Sonuçları Gör');
    expect(find.text('10 soruda 9 doğru • 1 yanlış'), findsOneWidget);
  });

  testWidgets('the test buttons fit a small phone with large text', (tester) async {
    await start(
      tester,
      sets: [StudySet(title: 'Set', cards: newWords('word', 2))],
      size: const Size(320, 568),
      textScale: 1.6,
    );
    await tap(tester, 'Test');
    await tester.scrollUntilVisible(
      find.text('Testi Başlat'),
      100,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tap(tester, 'Testi Başlat');
    for (var i = 1; i <= 2; i++) {
      await tester.scrollUntilVisible(
        find.text('A'),
        60,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      await tester.ensureVisible(find.text('A'));
      await tester.pumpAndSettle();
      await tap(tester, 'A');
      if (i < 2) await tap(tester, 'Devam Et');
    }
    for (final label in ['Önceki', 'Sonuçları Gör']) {
      expect(find.text(label).hitTestable(), findsOneWidget);
      // One line: no word is broken in the middle.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      );
      expect(paragraph.size.height, lessThan(40), reason: label);
    }
    expect(tester.takeException(), isNull);
  });

  /// A text on the page, also if its words can be tapped.
  Finder shown(String text) => find.byWidgetPredicate(
    (w) => w is Text && (w.data == text || w.semanticsLabel == text || _plain(w.textSpan) == text),
    skipOffstage: false,
  );

  testWidgets('a test asks a different sentence than the card and explains its words', (tester) async {
    // Words added before the test sentences existed have no sign of them in the saved set.
    final word = parseYdsCatalog(ydsWords).first.words.firstWhere((w) => w.word == 'unless').asNew();
    await start(
      tester,
      size: const Size(320, 568),
      textScale: 1.6,
      sets: [
        StudySet(title: 'Set', cards: [word]),
      ],
    );
    await tap(tester, 'Test');
    await tester.scrollUntilVisible(
      find.text('Testi Başlat'),
      100,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tap(tester, 'Testi Başlat');
    expect(
      tester.widget<GlossedText>(find.byType(GlossedText)).text,
      'Most plants soon die ________ they get enough water and sunlight.',
    );
    expect(find.textContaining('ölür', findRichText: true, skipOffstage: false), findsNothing);
    await tester.scrollUntilVisible(
      find.text('unless'),
      100,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.ensureVisible(find.text('unless'));
    await tester.pumpAndSettle();
    await tap(tester, 'unless');
    for (final text in [
      'Most plants soon die',
      'unless they get',
      'enough water and sunlight.',
      'Çoğu bitki kısa sürede ölür',
      'almazsa',
      'yeterince su ve güneş ışığı',
      // Then the whole translation, without parentheses.
      'Çoğu bitki, yeterince su ve güneş ışığı almazsa kısa sürede ölür.',
    ]) {
      expect(shown(text), findsOneWidget, reason: text);
    }
    expect(find.text(word.exampleSentence, skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });

  /// Starts a fill-in-the-blank test with one ready-made word from the first set.
  Future<Word> startWith(WidgetTester tester, String name, {Size? size, double textScale = 1}) async {
    final word = parseYdsCatalog(ydsWords).first.words.firstWhere((w) => w.word == name).asNew();
    await start(
      tester,
      sets: [
        StudySet(title: 'Set', cards: [word]),
      ],
      size: size ?? const Size(390, 844),
      textScale: textScale,
    );
    await tap(tester, 'Test');
    await tester.scrollUntilVisible(
      find.text('Testi Başlat'),
      100,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tap(tester, 'Testi Başlat');
    return word;
  }

  Finder glossed(String text) => find.descendant(
    of: find.byType(GlossedText),
    matching: find.byWidgetPredicate((w) => w is Text && w.textSpan?.toPlainText().startsWith(text) == true),
  );

  Future<void> tapWord(WidgetTester tester, String text) async {
    await tester.tap(glossed(text).hitTestable().last);
    await tester.pumpAndSettle();
  }

  Future<void> closePanel(WidgetTester tester) async {
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
  }

  testWidgets('a word in the sentence shows its meaning without giving the answer away', (tester) async {
    final word = await startWith(tester, 'affect');
    final before = openTest.restore(store.allWords);
    await tapWord(tester, 'strike');
    final panel = find.byType(BottomSheet);
    for (final text in ['strike', 'İsim', 'grev', 'Sete ekle']) {
      expect(
        find.descendant(of: panel, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    for (final secret in ['etkilemek', 'Grev', 'çalışacak']) {
      expect(find.textContaining(secret, findRichText: true, skipOffstage: false), findsNothing);
    }
    // The answer is only there as one of the four options.
    expect(find.text('affect'), findsOneWidget);
    await closePanel(tester);
    // Both words of a phrase open the whole phrase.
    for (final part in ['as', 'usual']) {
      await tapWord(tester, part);
      expect(find.text('as usual'), findsOneWidget);
      expect(find.text('her zamanki gibi'), findsOneWidget);
      await closePanel(tester);
    }
    expect(before, isNull);
    expect(openTest.restore(store.allWords), isNull, reason: 'looking is not an answer');
    expect(store.allWords.single.toJson(), word.toJson());
    await tap(tester, 'affect');
    await tester.drag(find.byType(PageList), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tapWord(tester, 'strike');
    expect(find.text('grev'), findsOneWidget);
    await closePanel(tester);
    expect(find.text('Skor: 1'), findsOneWidget);
  });

  testWidgets('tapped words are buttons for a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    await startWith(tester, 'affect');
    expect(
      tester.getSemantics(find.bySemanticsLabel('strike')),
      isSemantics(label: 'strike', isButton: true, hasTapAction: true),
    );
    expect(find.bySemanticsLabel('as usual'), findsOneWidget);
    // The sentence itself is read out in one piece.
    expect(
      find.bySemanticsLabel('The strike will boşluk only train passengers; buses will run as usual.'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('a tapped word joins a set once and stays there', (tester) async {
    await startWith(tester, 'affect');
    await tapWord(tester, 'passengers');
    await tap(tester, 'Sete ekle');
    await tap(tester, 'Yeni set: Testten eklediklerim');
    expect(find.text('Setinde var'), findsOneWidget);
    expect(find.text('Sete ekle'), findsNothing);
    await tap(tester, 'Setinde var');
    await closePanel(tester);
    // The test goes on as it was.
    expect(find.text('Soru 1 / 1'), findsOneWidget);
    await tapWord(tester, 'strike');
    await tap(tester, 'Sete ekle');
    expect(find.text('Yeni set: Testten eklediklerim'), findsNothing);
    await tap(tester, 'Testten eklediklerim');
    await start(tester, reopen: true);
    final added = store.sets.last;
    expect(added.title, 'Testten eklediklerim');
    expect(added.cards.map((w) => w.word), ['passenger', 'strike']);
    final passenger = added.cards.first;
    expect((passenger.meaning, passenger.partOfSpeech), ('yolcu', WordCategory.noun));
    expect(passenger.exampleSentence, startsWith('The strike will affect only train passengers;'));
    expect(passenger.isStudied, isFalse);
  });

  testWidgets('a ready-made word is added with everything known about it', (tester) async {
    final catalog = parseYdsCatalog(ydsWords);
    final ready = catalog[1].words.firstWhere((w) => w.word == 'cope with');
    final asked = catalog.first.words.first.asNew();
    final sentence = TestSentence(
      text: 'We contribute and cope with it. (Katkıda bulunur ve bununla başa çıkarız.)',
      keyWords: const {},
      glosses: [
        for (final type in [WordCategory.phrasalVerb, WordCategory.noun])
          WordGloss(
            text: type == WordCategory.noun ? 'it' : 'cope with',
            word: 'cope with',
            meaning: 'uğraşmak',
            partOfSpeech: type,
          ),
      ],
    );
    await start(
      tester,
      sets: [
        StudySet(title: 'Set', cards: [asked]),
      ],
    );
    Future<void> show() async {
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: GlossedText(sentence.english, sentence: sentence, style: const TextStyle(fontSize: 20)),
              ),
            ),
          );
      await tester.pumpAndSettle();
    }

    await show();
    await tapWord(tester, 'cope');
    await tap(tester, 'Sete ekle');
    await tap(tester, 'Set');
    final added = store.allWords.last;
    expect(
      added.toJson()
        ..remove('id')
        ..remove('nextReviewDate'),
      ready.toJson()
        ..remove('id')
        ..remove('nextReviewDate'),
    );
    // In another role the ready-made record would not fit.
    store.deleteSet(store.sets.single.id);
    await closePanel(tester);
    await tapWord(tester, 'it');
    await tap(tester, 'Sete ekle');
    await tap(tester, 'Yeni set: Testten eklediklerim');
    expect(
      (store.allWords.single.meaning, store.allWords.single.exampleSentence),
      ('uğraşmak', sentence.text),
    );
  });

  testWidgets('words can be tapped in the explanation too, but not the answer', (tester) async {
    await startWith(tester, 'affect', size: const Size(390, 1600));
    await tap(tester, 'affect');
    final explanation = find.byType(TranslatedSentence);
    await tester.tap(find.descendant(of: explanation, matching: glossed('passengers')));
    await tester.pumpAndSettle();
    expect(find.text('yolcu'), findsOneWidget);
    await closePanel(tester);
    expect(shown('The strike will affect'), findsOneWidget);
    expect(find.descendant(of: explanation, matching: glossed('affect')), findsNothing);
  });

  testWidgets('a synonym question explains the ready-made test sentence', (tester) async {
    final word = parseYdsCatalog(ydsWords).first.words.firstWhere((w) => w.word == 'affect').asNew();
    await start(
      tester,
      size: const Size(390, 1600),
      sets: [
        StudySet(title: 'Set', cards: [word]),
      ],
    );
    await tap(tester, 'Test');
    await tap(tester, 'Eş Anlam');
    await tap(tester, 'Testi Başlat');
    expect(find.byType(TranslatedSentence), findsNothing);
    await tester.tap(find.byWidgetPredicate((w) => w is Text && word.synonyms.contains(w.data)).first);
    await tester.pumpAndSettle();
    expect(shown('The strike will affect'), findsOneWidget);
    expect(shown('Grev etkileyecek'), findsOneWidget);
  });

  testWidgets('the card shows its sentence part by part until the user changes it', (tester) async {
    final word = parseYdsCatalog(ydsWords).first.words.firstWhere((w) => w.word == 'affect').asNew();
    Future<void> showBack(Word word, {double textScale = 1}) async {
      await tester.pumpWidget(const SizedBox());
      await start(
        tester,
        size: const Size(320, 568),
        textScale: textScale,
        sets: [
          StudySet(title: 'Set', cards: [word]),
        ],
      );
      await tap(tester, 'Set');
      await tap(tester, 'Bugünün kelimeleri (1)');
      expect(find.byType(TranslatedSentence), findsNothing);
      await tap(tester, word.word);
    }

    await showBack(word, textScale: 1.6);
    expect(shown('Lack of sleep'), findsOneWidget);
    expect(shown('Uyku eksikliği'), findsOneWidget);
    expect(shown(word.exampleSentence.split(' (').last.replaceAll(')', '')), findsOneWidget);
    expect(glossed('sleep'), findsNothing, reason: 'a tap turns the card');
    expect(tester.takeException(), isNull);

    await showBack(word.copyWith(exampleSentence: 'Noise affects me. (Gürültü beni etkiler.)'));
    expect(shown('Lack of sleep'), findsNothing);
    expect(shown('Noise affects me.'), findsOneWidget);
    expect(shown('Gürültü beni etkiler.'), findsOneWidget);

    await showBack(word.copyWith(exampleSentence: 'It (the noise) affects me.'));
    expect(
      find.descendant(of: find.byType(FlashcardScreen), matching: shown('It (the noise) affects me.')),
      findsOneWidget,
    );
  });

  testWidgets('words without a known meaning stay plain text', (tester) async {
    await start(
      tester,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            Word(
              word: 'umbrella',
              meaning: 'şemsiye',
              exampleSentence: 'She forgot her umbrella on the train. (Şemsiyesini trende unuttu.)',
            ),
          ],
        ),
      ],
    );
    await tap(tester, 'Test');
    await tap(tester, 'Testi Başlat');
    expect(find.text('She forgot her boşluk on the train.', findRichText: true), findsOneWidget);
    expect(glossed('train'), findsNothing);
  });

  testWidgets('the sentence and the panel fit a small phone with large text', (tester) async {
    await startWith(tester, 'affect', size: const Size(320, 568), textScale: 1.6);
    await tester.ensureVisible(glossed('passengers'));
    await tester.pumpAndSettle();
    await tapWord(tester, 'passengers');
    expect(find.text('yolcu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the progress shows test accuracy by type, without the retry round', (tester) async {
    Word noun(int i) => Word(word: 'word$i', meaning: 'anlam$i', partOfSpeech: WordCategory.noun);
    await start(
      tester,
      sets: [
        StudySet(title: 'Set', cards: [for (var i = 0; i < 10; i++) noun(i)]),
      ],
    );
    await tap(tester, 'İlerleme');
    expect(find.text('Test çözdükçe burada göreceksin.'), findsOneWidget);
    await tap(tester, 'Test');
    await tap(tester, 'Eş Anlam');
    await tap(tester, 'Testi Başlat');
    for (var i = 1; i < 10; i++) {
      await answerQuestion(tester, right: i > 2);
      await tap(tester, 'Devam Et');
    }
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap(tester, 'İlerleme');
    expect(find.text('9 soru'), findsOneWidget);
    expect(find.text('henüz az soru'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);

    await tap(tester, 'Test');
    await tap(tester, 'Devam et: Soru 10 / 10');
    await answerQuestion(tester, right: true);
    await tap(tester, 'Sonuçları Gör');
    await tap(tester, 'Yanlışları Tekrar Çöz (2)');
    await answerQuestion(tester, right: true);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap(tester, 'İlerleme');
    expect(find.text('10 soru'), findsOneWidget);
    expect(find.text('%80'), findsOneWidget);
    expect(find.text('henüz az soru'), findsNothing);
  });

  testWidgets('the accuracy by type fits a small phone with large text', (tester) async {
    await start(tester, sets: makeSampleSets(), size: const Size(320, 568), textScale: 1.6);
    for (final (i, type) in WordCategory.values.indexed) {
      for (var n = 0; n < (i.isEven ? 120 : 3); n++) {
        stats.logTestAnswer(type, isCorrect: true);
      }
    }
    await tap(tester, 'İlerleme');
    await tester.scrollUntilVisible(
      find.text('Zor kelimelerim'),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new test replaces the open one with its first answer', (tester) async {
    await start(tester, sets: makeSampleSets());
    await tap(tester, 'Test');
    await tap(tester, 'Eş Anlam');
    await tap(tester, 'Testi Başlat');
    for (var i = 0; i < 3; i++) {
      await answerQuestion(tester, right: true);
      await tap(tester, 'Devam Et');
    }
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Devam et: Soru 4 / 10'), findsOneWidget);
    // Opening a new test by mistake costs nothing.
    await tap(tester, 'Testi Başlat');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Devam et: Soru 4 / 10'), findsOneWidget);
    await tap(tester, 'Testi Başlat');
    await answerQuestion(tester, right: true);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Devam et: Soru 2 / 10'), findsOneWidget);
  });

  testWidgets('the options show what they mean only after the answer', (tester) async {
    await start(
      tester,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            for (final (word, meaning) in [
              ('keep', 'saklamak'),
              ('find', 'bulmak'),
              ('lose', 'kaybetmek'),
              ('buy', 'almak'),
            ])
              Word(
                word: word,
                meaning: meaning,
                partOfSpeech: WordCategory.verb,
                exampleSentence: 'I $word it.',
              ),
          ],
        ),
      ],
      size: const Size(320, 568),
      textScale: 1.6,
    );
    await tap(tester, 'Test');
    await tester.scrollUntilVisible(find.text('Testi Başlat'), 200);
    await tap(tester, 'Testi Başlat');
    const meanings = ['saklamak', 'bulmak', 'kaybetmek', 'almak'];
    for (final meaning in meanings) {
      expect(find.text(meaning, skipOffstage: false), findsNothing);
    }
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    final list = find.byType(PageList);
    for (final meaning in meanings) {
      // The options are in a random order, so each search starts at the top.
      await tester.drag(list, const Offset(0, 5000));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(find.text(meaning), list, const Offset(0, -60));
    }
  });

  testWidgets('the shuffle button changes the card and turns it back to the front', (tester) async {
    await start(tester, sets: makeSampleSets());
    await tap(tester, 'YDS Essential Vocabulary');
    await studyToday(tester);
    final words = store.sets.first.cards;
    Word shown() => words.singleWhere((w) => find.text(w.word).evaluate().isNotEmpty);
    final first = shown();
    await tap(tester, first.word);
    expect(find.text(first.meaning), findsOneWidget);
    await tester.tap(find.byTooltip('Karıştır'));
    await tester.pumpAndSettle();
    expect(find.text(first.meaning), findsNothing);
    expect(shown().id, isNot(first.id));
    expect(find.text('1 / 5'), findsOneWidget);
    expect(store.allWords.any((w) => w.isStudied), isFalse);
    await answerCards(tester, 4);
    expect(
      tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.shuffle_rounded)).onPressed,
      isNull,
    );
  });

  const fillButton = 'Hazır listede var: Bilgileri doldur';

  testWidgets('a typed word can be filled from the ready words', (tester) async {
    await start(tester, size: const Size(390, 1600));
    await tester.tap(find.byTooltip('Yeni Set'));
    await tester.pumpAndSettle();
    Future<void> type(int field, String text) async {
      await tester.enterText(find.byType(TextField).at(field), text);
      await tester.pumpAndSettle();
    }

    await type(0, 'Benim Setim');
    await tap(tester, 'Kelime Ekle');
    expect(find.text(fillButton), findsNothing);
    await type(1, 'zebra');
    expect(find.text(fillButton), findsNothing);
    await type(1, ' Carry Out ');
    await type(2, 'yapmak');
    await tap(tester, fillButton);
    expect(find.text(fillButton), findsNothing);
    await tap(tester, 'Kaydet');

    final ready = findYdsWord(parseYdsCatalog(ydsWords), 'carry out')!;
    final word = store.sets.single.cards.single;
    expect(word.meaning, 'yapmak');
    expect((word.partOfSpeech, word.collocation), (WordCategory.phrasalVerb, ready.collocation));
    expect(word.synonyms, ready.synonyms);
    expect(word.exampleSentence, ready.exampleSentence);
    expect(word.isStudied, isFalse);
  });

  testWidgets('filling keeps the progress and is not offered for another word type', (tester) async {
    final studied = Word(
      word: 'reduce',
      meaning: 'azaltmak',
      partOfSpeech: WordCategory.verb,
      masteryLevel: 3,
      wrongCount: 2,
      isKnown: true,
    );
    await start(
      tester,
      size: const Size(320, 2400),
      textScale: 1.6,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            studied,
            Word(word: 'access', meaning: 'erişmek', partOfSpeech: WordCategory.verb),
          ],
        ),
      ],
    );
    await tap(tester, 'Set');
    await tap(tester, 'Düzenle');
    // "access" is a noun in the ready list, so only "reduce" gets the button.
    expect(find.text(fillButton), findsOneWidget);
    await tap(tester, fillButton);
    expect(tester.takeException(), isNull);
    await tap(tester, 'Kaydet');
    final [word, other] = store.sets.single.cards;
    expect((word.id, word.masteryLevel, word.wrongCount), (studied.id, 3, 2));
    expect((word.meaning, word.exampleSentence.isNotEmpty), ('azaltmak', true));
    expect(other.exampleSentence, isEmpty);
    expect(other.synonyms, isEmpty);
  });

  testWidgets('a new set is saved, and leaving with changes asks first', (tester) async {
    await start(tester, sets: makeSampleSets());
    await tester.tap(find.byTooltip('Yeni Set'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Benim Setim');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler silinsin mi?'), findsOneWidget);
    await tap(tester, 'İptal');
    await tap(tester, 'Kelime Ekle');
    expect(find.text('Kelimeler (1)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'keep');
    await tester.enterText(find.byType(TextField).at(2), 'saklamak');
    await tester.pumpAndSettle();
    await tap(tester, 'Kaydet');
    expect(find.text('Benim Setim'), findsOneWidget);
    expect(store.sets.last.cards.single.meaning, 'saklamak');
  });

  testWidgets('a ready-made set is added once, as a new set', (tester) async {
    await start(tester);
    await tap(tester, 'YDS kelimelerine göz at');
    await tap(tester, 'YDS Temel 1');
    await tap(tester, 'Tümünü ekle (20)');
    expect(find.text('Hepsi setlerinde var'), findsOneWidget);
    expect(store.sets, hasLength(1));
    expect(store.sets.last.title, 'YDS Temel 1');
    expect(store.sets.last.cards, hasLength(20));
    expect(store.sets.last.cards.every((w) => !w.isStudied), isTrue);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('20 kelime, hepsi setlerinde'), findsOneWidget);
  });

  testWidgets('ticked words can join an existing set', (tester) async {
    await start(tester, sets: makeSampleSets());
    store.saveSet(
      StudySet(
        title: 'Benim Setim',
        cards: [Word(word: 'Contribute', meaning: 'x')],
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, 'YDS Kelimeleri');
    await tap(tester, 'YDS Temel 1');
    expect(find.text('Setinde var'), findsOneWidget);
    expect(find.text('Kalanları ekle (19)'), findsOneWidget);
    await tap(tester, 'affect');
    await tap(tester, 'Seçilenleri ekle (1)');
    await tap(tester, 'Benim Setim');
    expect(store.sets.last.cards.map((w) => w.word), ['Contribute', 'affect']);
    expect(store.sets.where((s) => s.title == 'YDS Temel 1'), isEmpty);
    expect(find.text('Kalanları ekle (18)'), findsOneWidget);
  });

  testWidgets('only the hard words are studied from their list, due or not', (tester) async {
    final later = DateTime.now().add(const Duration(days: 3));
    await start(
      tester,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            Word(word: 'hard', meaning: 'zor', masteryLevel: 2, wrongCount: 4, nextReviewDate: later),
            Word(word: 'easy', meaning: 'kolay'),
            Word(word: 'learned', meaning: 'öğrenilmiş', masteryLevel: 3, wrongCount: 4),
          ],
        ),
      ],
    );
    await tap(tester, 'İlerleme');
    await tester.scrollUntilVisible(find.text('Zor kelimelerim'), 200);
    await tap(tester, 'Zor kelimelerim');
    await tap(tester, 'Çalış (1)');
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('hard'), findsOneWidget);
    await tester.tap(find.byTooltip('Biliyorum'));
    await tester.pumpAndSettle();
    expect(find.text('Zor kelimelerini bitirdin!'), findsOneWidget);
    final word = store.allWords.first;
    expect((word.masteryLevel, word.wrongCount), (2, 4));
    expect(word.nextReviewDate.difference(later).inSeconds, 0);
    await tap(tester, 'Tamam');
    expect(find.text('Çalış (1)'), findsOneWidget);
  });

  testWidgets('without hard words there is nothing to study', (tester) async {
    await start(tester, sets: makeSampleSets());
    await tap(tester, 'İlerleme');
    await tester.scrollUntilVisible(find.text('Zor kelimelerim'), 200);
    await tap(tester, 'Zor kelimelerim');
    expect(find.text('Zor kelimen yok.'), findsOneWidget);
    expect(find.textContaining('Çalış'), findsNothing);
  });

  testWidgets('hard words and card details fit a small phone with large text', (tester) async {
    await start(
      tester,
      size: const Size(320, 568),
      textScale: 1.6,
      sets: [
        StudySet(
          title: 'Set',
          cards: [
            Word(
              word: 'take over',
              meaning: 'devralmak, ele geçirmek',
              synonyms: ['take control of', 'assume control of'],
              collocation: 'take over a company',
              exampleSentence: 'Her assistant will take over the department. (Bölümü yardımcısı devralacak.)',
              wrongCount: 3,
            ),
          ],
        ),
      ],
    );
    await tap(tester, 'İlerleme');
    await tester.scrollUntilVisible(find.text('Zor kelimelerim'), 200);
    await tester.pumpAndSettle();
    await tap(tester, 'Zor kelimelerim');
    await tap(tester, 'Çalış (1)');
    await tap(tester, 'take over');
    expect(find.textContaining('Kalıp: take over a company'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching to English changes the whole app', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    await tap(tester, 'English');
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('My Sets'), findsWidgets);
  });

  testWidgets('an unreadable file shows the recovery screen', (tester) async {
    File('${directory.path}/${SetStorage.fileName}').writeAsStringSync('damaged');
    await start(tester);
    expect(find.text('Setlerin okunamadı'), findsOneWidget);
    await tap(tester, 'Yeni Başla');
    await tap(tester, 'Yeni Başla');
    expect(find.text('YDS kelimelerine göz at'), findsOneWidget);
  });

  testWidgets('nothing overflows on a small phone with large text', (tester) async {
    await start(tester, sets: makeSampleSets(), size: const Size(320, 568), textScale: 1.6);
    for (final tab in ['YDS Kelimeleri', 'Test', 'İlerleme']) {
      await tap(tester, tab);
    }
    await tap(tester, 'YDS Kelimeleri');
    await tap(tester, 'YDS Temel 1');
    await tap(tester, 'contribute');
    await tap(tester, 'Seçilenleri ekle (1)');
    await tap(tester, 'Yeni set: YDS Temel 1');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap(tester, 'Setlerim');
    await tap(tester, 'YDS Essential Vocabulary');
    // The note about the added word covers the row for a few seconds.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await studyToday(tester);
    await tester.tapAt(const Offset(160, 250));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the empty start fits a small phone with large text', (tester) async {
    await start(tester, size: const Size(320, 568), textScale: 1.6);
    expect(find.text('YDS kelimelerine göz at'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
