import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/flashcard_session.dart';
import 'package:lexiflow/models.dart';
import 'package:lexiflow/quiz_generator.dart';
import 'package:lexiflow/quiz_session.dart';
import 'package:lexiflow/sample_sets.dart';
import 'package:lexiflow/srs_engine.dart';
import 'package:lexiflow/stats.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final words = [for (final set in makeSampleSets()) ...set.cards];

  group('review', () {
    test('right answers wait 1, 3, 7, 14 and 30 days', () {
      final now = DateTime(2027, 3, 1, 21, 30);
      var word = words.first;
      final days = <int>[];
      for (var i = 0; i < 6; i++) {
        word = SrsEngine.review(word, isKnown: true, now: now);
        days.add(
          DateTime.utc(
            word.nextReviewDate.year,
            word.nextReviewDate.month,
            word.nextReviewDate.day,
          ).difference(DateTime.utc(2027, 3, 1)).inDays,
        );
        expect(word.nextReviewDate.hour, 21);
      }
      expect(days, [1, 3, 7, 14, 30, 30]);
      expect(word.masteryLevel, 5);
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

  group('questions', () {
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

    test('inflected and irregular forms are hidden', () {
      expect(QuizGenerator.maskWord('Bring about', 'It brought about change.'), 'It ________ change.');
      expect(QuizGenerator.maskWord('Mitigate', 'Mitigating risk is hard.'), '________ risk is hard.');
      expect(QuizGenerator.maskWord('Rule out', 'He called.'), isNull);
    });

    test('a word without a sentence or synonyms is asked by its meaning', () {
      final word = Word(word: 'plain', meaning: 'sade');
      for (final mode in QuizMode.values) {
        expect(QuizGenerator.generate([word], mode: mode).single.mode, QuizMode.meaning);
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
