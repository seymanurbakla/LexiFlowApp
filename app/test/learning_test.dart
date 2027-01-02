import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/flashcard_session.dart';
import 'package:lexiflow/models.dart';
import 'package:lexiflow/open_test.dart';
import 'package:lexiflow/quiz_generator.dart';
import 'package:lexiflow/quiz_session.dart';
import 'package:lexiflow/settings.dart';
import 'package:lexiflow/srs_engine.dart';
import 'package:lexiflow/stats.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sample_sets.dart';

void main() {
  final words = [for (final set in makeSampleSets()) ...set.cards];

  group('review', () {
    final start = DateTime(2027, 3, 1, 21, 30);
    int daysBetween(DateTime a, DateTime b) =>
        DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

    test('right answers on the due day wait 1, 3, 7, 14 and 30 days', () {
      var word = words.first.copyWith(nextReviewDate: start);
      final days = <int>[];
      for (var i = 0; i < 6; i++) {
        final now = word.nextReviewDate;
        word = SrsEngine.review(word, isKnown: true, now: now);
        days.add(daysBetween(now, word.nextReviewDate));
        expect(word.nextReviewDate.hour, 21);
      }
      expect(days, [1, 3, 7, 14, 30, 30]);
      expect(word.masteryLevel, 5);
    });

    test('five right answers on the same day raise the level only once', () {
      var word = words.first.copyWith(nextReviewDate: start);
      for (var i = 0; i < 5; i++) {
        word = SrsEngine.review(word, isKnown: true, now: start.add(Duration(minutes: i)));
      }
      expect(word.masteryLevel, 1);
      expect(word.nextReviewDate, DateTime(2027, 3, 2, 21, 30));
    });

    test('a wrong answer counts even before the due day', () {
      final early = words.first.copyWith(masteryLevel: 4, nextReviewDate: DateTime(2027, 3, 9));
      final word = SrsEngine.review(early, isKnown: false, now: start);
      expect((word.masteryLevel, word.nextReviewDate), (0, start));
    });

    test('a hard word leaves the list at level 3 and returns when missed', () {
      final hard = words.first.copyWith(wrongCount: 5, nextReviewDate: start);
      expect(hard.copyWith(masteryLevel: 2).isHard, isTrue);
      final learned = hard.copyWith(masteryLevel: 3);
      expect(learned.isHard, isFalse);
      expect(SrsEngine.review(learned, isKnown: false, now: start).isHard, isTrue);
      expect(words.first.copyWith(wrongCount: 2).isHard, isFalse);
    });

    test('a wrong answer goes back to level 0 and is due at once', () {
      final now = DateTime(2027, 3, 1);
      final word = SrsEngine.review(words.first.copyWith(masteryLevel: 4), isKnown: false, now: now);
      expect((word.masteryLevel, word.wrongCount, word.isKnown, word.nextReviewDate), (0, 1, false, now));
    });
  });

  test('missed cards come back until they are known', () {
    final session = FlashcardSession(words.take(2).toList());
    final missed = session.current!;
    session.answer(isKnown: false);
    session.answer(isKnown: true);
    expect(session.isFinished, isFalse);
    expect(session.roundLength, 1);
    expect(session.current!.id, missed.id);
    session.answer(isKnown: true);
    expect(session.isFinished, isTrue);
    expect((session.known, session.unknown), (2, 1));
  });

  test('words that are not due can be practised without moving up', () {
    final later = DateTime.now().add(const Duration(days: 3));
    final early = [
      for (final w in words.take(2)) w.copyWith(masteryLevel: 2, wrongCount: 4, nextReviewDate: later),
    ];
    final session = FlashcardSession(early);
    expect(session.roundLength, 2);
    final last = early.singleWhere((w) => w.id != session.current!.id);
    final known = session.answer(isKnown: true);
    expect((known.masteryLevel, known.wrongCount, known.nextReviewDate), (2, 4, later));
    final missed = session.answer(isKnown: false);
    expect((missed.masteryLevel, missed.wrongCount), (0, 5));
    expect(missed.isDue(DateTime.now()), isTrue);
    expect((session.roundLength, session.current!.id), (1, last.id));
    session.answer(isKnown: true);
    expect(session.isFinished, isTrue);
  });

  group('card order', () {
    final many = [
      for (var i = 0; i < 12; i++) Word(word: 'review$i', meaning: '', masteryLevel: 1),
      for (var i = 0; i < 12; i++) Word(word: 'new$i', meaning: ''),
    ];
    List<Word> cards(FlashcardSession session) => [
      for (final count = session.roundLength; session.position <= count && !session.isFinished;)
        session.answer(isKnown: true),
    ];

    test('every session has its own order, with reviews before new words', () {
      final orders = <String>{};
      for (var run = 0; run < 10; run++) {
        final shown = cards(FlashcardSession(many));
        expect(shown.map((w) => w.id).toSet(), many.map((w) => w.id).toSet());
        expect(shown.take(12).every((w) => w.word.startsWith('review')), isTrue);
        orders.add(shown.map((w) => w.word).join());
      }
      expect(orders.length, greaterThan(1));
    });

    test('the button mixes only the cards that are left and changes the one on screen', () {
      for (var run = 0; run < 30; run++) {
        final session = FlashcardSession(many);
        final done = [for (var i = 0; i < 3; i++) session.answer(isKnown: true).id];
        final shown = session.current!.id;
        session.shuffle();
        expect((session.position, session.remaining, session.known), (4, 21, 3));
        expect(session.current!.id, isNot(shown));
        final rest = cards(session).map((w) => w.id).toList();
        expect(rest, hasLength(21));
        expect({...done, ...rest}, many.map((w) => w.id).toSet());
      }
    });

    test('a card that was just missed does not open the next round', () {
      for (var run = 0; run < 30; run++) {
        final session = FlashcardSession(many.take(3).toList());
        late String last;
        for (var i = 0; i < 3; i++) {
          last = session.answer(isKnown: false).id;
        }
        expect(session.current!.id, isNot(last));
      }
    });

    test('the new words of the day come from the whole set', () {
      final picked = {
        for (var run = 0; run < 40; run++)
          for (final w in SrsEngine.studyWords(many, newLimit: 5))
            if (!w.isStudied) w.word,
      };
      expect(picked.length, greaterThan(5));
    });
  });

  group('questions', () {
    test('a close word does not come back as the synonym of another word', () {
      Word word(String name, List<String> synonyms) =>
          Word(word: name, meaning: '$name-tr', synonyms: synonyms, partOfSpeech: WordCategory.verb);
      final pool = [
        word('reduce', ['decrease']),
        word('decline', ['decrease']),
        word('deteriorate', ['decline']),
      ];
      for (var run = 0; run < 50; run++) {
        final q = QuizGenerator.generate([pool.first], mode: QuizMode.synonym, distractorPool: pool).single;
        expect(q.options, isNot(contains('decline')));
      }
    });

    test('every option is explained, also the ones that fill up a small set', () {
      for (final pool in [words, words.take(1).toList()]) {
        for (final mode in QuizMode.values) {
          for (final q in QuizGenerator.generate(pool, mode: mode)) {
            expect(q.optionNotes.keys, unorderedEquals(q.options), reason: '${q.word.word} ${mode.name}');
            expect(q.optionNotes[q.correctAnswer], q.word.meaning);
            for (final w in pool) {
              if (q.mode != QuizMode.synonym && q.options.contains(w.word.toLowerCase())) {
                expect(q.optionNotes[w.word.toLowerCase()], w.meaning);
              }
            }
          }
        }
      }
    });

    test('every type has four different options with the answer among them', () {
      for (final mode in QuizMode.values) {
        for (var run = 0; run < 50; run++) {
          final questions = QuizGenerator.generate(words, mode: mode);
          expect(questions, hasLength(10));
          for (final q in questions) {
            expect(
              q.options.map((o) => o.toLowerCase()).toSet(),
              hasLength(4),
              reason: '$mode ${q.word.word}',
            );
            expect(q.options, contains(q.correctAnswer));
          }
        }
      }
    });

    test('due words come first, then new ones, then words that can wait', () {
      final past = DateTime.now().subtract(const Duration(hours: 1));
      final future = DateTime.now().add(const Duration(days: 5));
      final waiting = [
        for (var i = 0; i < 5; i++)
          Word(
            word: 'waiting',
            meaning: '',
            masteryLevel: 2,
            isKnown: true,
            wrongCount: 9,
            nextReviewDate: future,
          ),
      ];
      final fresh = [for (var i = 0; i < 5; i++) Word(word: 'new', meaning: '', nextReviewDate: past)];
      final due = [
        Word(word: 'due', meaning: '', masteryLevel: 1, isKnown: true, nextReviewDate: past),
        Word(word: 'due', meaning: '', wrongCount: 1, nextReviewDate: past),
      ];
      final order = QuizGenerator.prioritize([...waiting, ...fresh, ...due]).map((w) => w.word).toList();
      expect(order, [...List.filled(2, 'due'), ...List.filled(5, 'new'), ...List.filled(5, 'waiting')]);
    });

    test('the same words do not lead every test', () {
      final past = DateTime.now().subtract(const Duration(hours: 1));
      final due = [
        for (var i = 0; i < 20; i++) Word(word: '$i', meaning: '', wrongCount: i + 1, nextReviewDate: past),
      ];
      final asked = <String>{};
      for (var run = 0; run < 50; run++) {
        asked.addAll(QuizGenerator.prioritize(due).take(10).map((w) => w.word));
      }
      expect(asked, hasLength(20));
    });

    test('a single word still gets four options', () {
      for (final mode in QuizMode.values) {
        expect(QuizGenerator.generate([words.first], mode: mode).single.options, hasLength(4));
      }
    });

    test('every sample sentence can be asked without giving the answer away', () {
      final questions = QuizGenerator.generate(words, mode: QuizMode.cloze, count: words.length);
      expect(questions, hasLength(23));
      for (final q in questions) {
        expect(q.mode, QuizMode.cloze, reason: q.word.word);
        expect(q.prompt, contains(QuizGenerator.blank));
        expect(q.prompt.toLowerCase(), isNot(contains(q.correctAnswer)));
        expect(q.prompt, isNot(contains('(')));
        expect(q.options, [for (final o in q.options) o.toLowerCase()]);
      }
    });

    test('a word with a shared meaning is never a wrong option', () {
      Word word(String name, String meaning, List<String> synonyms) => Word(
        word: name,
        meaning: meaning,
        synonyms: synonyms,
        partOfSpeech: WordCategory.preposition,
        exampleSentence: 'The match was stopped $name heavy rain.',
      );
      final pool = [
        word('due to', 'nedeniyle', ['because of']),
        // Linked only through a shared synonym, and only from one side.
        word('on account of', 'yüzünden', ['because of']),
        word('as a result of', 'sonucunda', ['due to']),
        word('despite', '-e rağmen', ['in spite of']),
      ];
      for (final mode in QuizMode.values) {
        for (var i = 0; i < 30; i++) {
          final q = QuizGenerator.generate([pool.first], mode: mode, distractorPool: pool).single;
          expect(q.options.toSet(), hasLength(4));
          for (final close in ['on account of', 'as a result of', 'yüzünden', 'sonucunda']) {
            expect(q.options, isNot(contains(close)), reason: mode.name);
          }
        }
      }
    });

    test('inflected and irregular forms are hidden', () {
      expect(QuizGenerator.maskWord('Bring about', 'It brought about change.'), 'It ________ change.');
      expect(QuizGenerator.maskWord('Mitigate', 'Mitigating risk is hard.'), '________ risk is hard.');
      expect(QuizGenerator.maskWord('Rule out', 'He called.'), isNull);
    });

    test('a word without a sentence or synonyms is asked from Turkish to English', () {
      final word = Word(word: 'Plain', meaning: 'sade, düz', partOfSpeech: WordCategory.adjective);
      final pool = [
        word,
        // Also right, although no synonym links them.
        Word(word: 'simple', meaning: 'Basit; sade', partOfSpeech: WordCategory.adjective),
        for (final name in ['loud', 'late', 'wide', 'deep'])
          Word(word: name, meaning: '$name-tr', partOfSpeech: WordCategory.adjective),
      ];
      for (final mode in QuizMode.values) {
        for (var run = 0; run < 30; run++) {
          for (final others in [
            pool,
            [word],
          ]) {
            final q = QuizGenerator.generate([word], mode: mode, distractorPool: others).single;
            expect((q.mode, q.correctAnswer), (QuizMode.meaning, 'plain'));
            expect(q.prompt, contains('"sade, düz"'));
            expect(q.prompt.toLowerCase(), isNot(contains('plain')));
            expect(q.options.toSet(), hasLength(4));
            expect(q.options.where((o) => o == 'plain'), hasLength(1));
            expect(q.options, isNot(contains('simple')));
          }
        }
      }
    });
  });

  test('a test counts the score and can retry the wrong words', () {
    final session = QuizSession(pool: words.take(3).toList(), mode: QuizMode.meaning);
    final missed = session.question.word;
    session.answer(session.question.options.firstWhere((o) => o != session.question.correctAnswer));
    expect(session.answer(session.question.correctAnswer), isNull, reason: 'one answer per question');
    session.next();
    while (!session.isFinished) {
      session.answer(session.question.correctAnswer);
      session.next();
    }
    expect((session.score, session.percent), (2, 66));
    session.retryWrong();
    expect(session.questions.single.word.id, missed.id);
    expect(session.questions.single.word.wrongCount, 1);
    session.answer(session.question.correctAnswer);
    session.next();
    expect(session.percent, 100);
    session.restart();
    expect(session.questions, hasLength(3));
  });

  test('looking back changes nothing, and continuing goes to the first open question', () {
    final session = QuizSession(pool: words, mode: QuizMode.cloze);
    session.previous();
    expect(session.index, 0);
    final wrong = session.question.options.firstWhere((o) => o != session.question.correctAnswer);
    session
      ..answer(wrong)
      ..next();
    for (var i = 0; i < 2; i++) {
      session
        ..answer(session.question.correctAnswer)
        ..next();
    }
    final before = '${session.toJson()}';
    session
      ..previous()
      ..previous()
      ..previous();
    expect((session.index, session.selected, session.isCorrect), (0, wrong, false));
    expect(session.answer(session.question.correctAnswer), isNull);
    expect((session.score, session.wrongWords.length, '${session.toJson()}'), (2, 1, before));
    session.next();
    expect((session.index, session.isAnswered), (3, false));
    // An open question cannot be skipped.
    session.next();
    expect(session.index, 3);
  });

  group('an open test', () {
    Future<OpenTest> openTest([Map<String, Object> saved = const {}]) async {
      SharedPreferences.setMockInitialValues(saved);
      return OpenTest(await SharedPreferences.getInstance());
    }

    test('keeps every question and answer', () async {
      final saved = await openTest();
      expect(saved.restore(words), isNull);
      for (final mode in QuizMode.values) {
        final session = QuizSession(pool: words, mode: mode);
        final first = session.answer(session.question.correctAnswer)!;
        session.next();
        final second = session.answer(
          session.question.options.firstWhere((o) => o != session.question.correctAnswer),
        )!;
        saved.save(session);
        final now = [for (final w in words) w.id == first.id ? first : (w.id == second.id ? second : w)];
        final restored = saved.restore(now)!;
        expect((restored.mode, restored.index, restored.score, restored.isAnswered), (mode, 2, 1, false));
        expect(restored.wrongWords.single.wrongCount, 1);
        expect(restored.pool.map((w) => w.id), session.pool.map((w) => w.id));
        for (final (i, q) in restored.questions.indexed) {
          final old = session.questions[i];
          expect(
            (q.word.id, q.mode, q.prompt, q.correctAnswer),
            (old.word.id, old.mode, old.prompt, old.correctAnswer),
          );
          expect(q.options, old.options);
          expect(q.optionNotes, old.optionNotes);
        }
      }
    });

    test('remembers that the missed words are asked again', () async {
      final saved = await openTest();
      final session = QuizSession(pool: words.take(2).toList(), mode: QuizMode.meaning);
      for (var i = 0; i < 2; i++) {
        session.answer(session.question.options.firstWhere((o) => o != session.question.correctAnswer));
        session.next();
      }
      expect(session.isRetry, isFalse);
      session
        ..retryWrong()
        ..answer(session.question.correctAnswer);
      saved.save(session);
      final restored = saved.restore(words)!;
      expect(restored.isRetry, isTrue);
      restored.restart();
      expect(restored.isRetry, isFalse);
      // A test saved before this was stored.
      final old = session.toJson()..remove('isRetry');
      expect(QuizSession.fromJson(old, words)!.isRetry, isFalse);
    });

    test('skips deleted words and counts only what is left', () async {
      final saved = await openTest();
      final session = QuizSession(pool: words, mode: QuizMode.meaning);
      for (var i = 0; i < 3; i++) {
        session.answer(session.question.correctAnswer);
        session.next();
      }
      saved.save(session);
      final asked = [for (final q in session.questions) q.word.id];
      List<Word> without(Set<String> ids) => words.where((w) => !ids.contains(w.id)).toList();
      final restored = saved.restore(without({asked[0], asked[3]}))!;
      expect((restored.questions.length, restored.index, restored.score), (8, 2, 2));
      expect(restored.question.word.id, asked[4]);
      // All the open questions are gone: only the results are left.
      final done = saved.restore(without(asked.skip(3).toSet()))!;
      expect((done.isFinished, done.score, done.percent), (true, 3, 100));
      expect(saved.restore(without(asked.toSet())), isNull);
      saved.clear();
      expect(saved.restore(words), isNull);
    });

    test('a meaning test saved before the type was removed can be continued', () async {
      final [first, second, ...] = words;
      Map<String, Object> question(Word word) => {
        'word': word.id,
        'mode': 'meaning',
        'prompt': '"${word.word}" kelimesinin Türkçe karşılığı aşağıdakilerden hangisidir?',
        'options': ['a', word.meaning, 'b', 'c'],
        'correctAnswer': word.meaning,
        'optionNotes': {word.meaning: word.word},
      };
      final saved = await openTest({
        OpenTest.key: jsonEncode({
          'mode': 'meaning',
          'pool': [first.id, second.id],
          'questions': [
            {...question(first), 'answer': first.meaning},
            question(second),
          ],
        }),
      });
      final session = saved.restore(words)!;
      expect((session.mode, session.index, session.score), (QuizMode.meaning, 1, 1));
      session
        ..answer(second.meaning)
        ..next();
      expect((session.isFinished, session.score), (true, 2));
      session.restart();
      expect(session.question.prompt, contains(session.question.word.meaning));
    });

    test('unreadable data counts as no test', () async {
      for (final text in ['', '{', '[]', '{"mode":"other"}', '{"mode":"cloze","pool":[],"questions":[]}']) {
        expect((await openTest({OpenTest.key: text})).restore(words), isNull, reason: text);
      }
    });
  });

  test('due reviews all come first, then new words up to the limit', () {
    final now = DateTime(2027, 3, 1);
    final past = now.subtract(const Duration(days: 1));
    Word word(String name, int level, DateTime date) =>
        Word(word: name, meaning: '', masteryLevel: level, nextReviewDate: date);
    final mixed = [
      for (var i = 0; i < 20; i++) word('new', 0, past),
      for (var i = 0; i < 12; i++) word('review', 2, past),
      word('waiting', 2, now.add(const Duration(days: 1))),
    ];
    List<String> names(int limit) => [
      for (final w in SrsEngine.studyWords(mixed, newLimit: limit, now: now)) w.word,
    ];
    expect(names(5), [...List.filled(12, 'review'), ...List.filled(5, 'new')]);
    expect(names(0), List.filled(12, 'review'));
  });

  group('stats', () {
    Future<StudyStats> stats(DateTime Function() clock, [Map<String, Object> saved = const {}]) async {
      SharedPreferences.setMockInitialValues(saved);
      return StudyStats(await SharedPreferences.getInstance(), clock: clock);
    }

    test('the streak grows by day and ends after a missed one', () async {
      var now = DateTime(2027, 2, 28, 23);
      final s = await stats(() => now);
      s
        ..logCorrectAnswer()
        ..logCorrectAnswer();
      expect((s.streak, s.correctToday), (1, 2));
      now = DateTime(2027, 3, 1, 1);
      expect((s.streak, s.correctToday), (1, 0));
      s.logCorrectAnswer();
      expect((s.streak, s.correctToday), (2, 1));
      now = DateTime(2027, 3, 3);
      expect(s.streak, 0);
      s.logCorrectAnswer();
      expect(s.streak, 1);
    });

    test('new words and the extra ones start again the next day, the streak goes on', () async {
      var now = DateTime(2027, 2, 28, 23, 59);
      final s = await stats(() => now);
      s.logCorrectAnswer();
      for (var i = 0; i < 5; i++) {
        s.logNewWord();
      }
      expect((s.newWordsToday, s.newWordsLeft(5), s.newWordsLeft(10)), (5, 0, 5));
      s.allowMoreNewWords(5);
      expect(s.newWordsLeft(5), 5);
      s.logNewWord();
      expect((s.newWordsToday, s.newWordsLeft(5)), (6, 4));
      now = DateTime(2027, 3, 1);
      expect((s.newWordsToday, s.newWordsLeft(5), s.streak), (0, 5, 1));
      s.logNewWord();
      expect((s.newWordsToday, s.newWordsLeft(5)), (1, 4));
    });

    test('more new words can be taken after the limit was lowered', () async {
      final s = await stats(() => DateTime(2027, 3, 1));
      for (var i = 0; i < 12; i++) {
        s.logNewWord();
      }
      expect(s.newWordsLeft(5), 0);
      s.allowMoreNewWords(5);
      expect(s.newWordsLeft(5), 5);
    });

    test('test answers are counted by type, the hardest first', () async {
      final s = await stats(DateTime.now);
      expect(s.accuracyByType, isEmpty);
      void log(WordCategory type, int right, int total) {
        for (var i = 0; i < total; i++) {
          s.logTestAnswer(type, isCorrect: i < right);
        }
      }

      log(WordCategory.noun, 9, 10);
      log(WordCategory.preposition, 9, 20);
      log(WordCategory.verb, 0, 9);
      log(WordCategory.adverb, 0, 2);
      List<Object> rows(StudyStats s) => [
        for (final t in s.accuracyByType) (t.category, t.right, t.total, t.isReliable),
      ];
      final expected = [
        (WordCategory.preposition, 9, 20, true),
        (WordCategory.noun, 9, 10, true),
        (WordCategory.verb, 0, 9, false),
        (WordCategory.adverb, 0, 2, false),
      ];
      expect(rows(s), expected);
      expect(rows(StudyStats(await SharedPreferences.getInstance())), expected);
      log(WordCategory.verb, 0, 1);
      expect(s.accuracyByType.first.category, WordCategory.verb);
    });

    test('unreadable answers by type count as none and can be counted again', () async {
      for (final text in ['', '{', '[]', '{"noun":3}', '{"noun":[1]}']) {
        final s = await stats(DateTime.now, {'testAnswersByType': text});
        expect(s.accuracyByType, isEmpty, reason: text);
        s.logTestAnswer(WordCategory.noun, isCorrect: true);
        expect(s.accuracyByType.single.total, 1, reason: text);
      }
    });

    test('every saved key may be read and written by the app', () {
      expect(AppSettings.keys, contains(AppSettings.dailyNewWordsKey));
      expect(
        StudyStats.keys,
        containsAll(['testAnswersByType', 'newWordsToday', 'newWordsAllowedToday', 'lastNewWordsDateString']),
      );
    });

    test('values saved by the first iOS version continue', () async {
      final s = await stats(() => DateTime(2027, 1, 1), {
        'currentStreak': 6,
        'lastStudyDateString': '2026-12-31',
        'wordsLearnedToday': 9,
        'lastWordLearnedDateString': '2026-12-31',
      });
      expect((s.streak, s.correctToday), (6, 0));
      s.logCorrectAnswer();
      expect(s.streak, 7);
    });
  });
}
