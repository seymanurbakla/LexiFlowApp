import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/models.dart';
import 'package:lexiflow/quiz_generator.dart';
import 'package:lexiflow/yds_catalog.dart';

void main() {
  final json = File('assets/yds_words.json').readAsStringSync();
  final catalog = parseYdsCatalog(json);
  final words = [for (final set in catalog) ...set.words];

  test('every level has sets of 20 words', () {
    expect(catalog.map((s) => s.level).toSet(), YdsLevel.values.toSet());
    for (final set in catalog) {
      expect(set.words, hasLength(20), reason: set.title);
    }
    expect(catalog.map((s) => s.title).toSet(), hasLength(catalog.length));
  });

  test('every word is complete and appears once', () {
    for (final set in jsonDecode(json) as List) {
      for (final word in (set as Map)['words'] as List) {
        // An unknown type would silently become a noun.
        expect(WordCategory.values.map((c) => c.name), contains((word as Map)['partOfSpeech']));
      }
    }
    for (final w in words) {
      expect(w.word, w.word.trim().toLowerCase());
      expect(w.meaning, isNotEmpty, reason: w.word);
      expect(w.synonyms, isNotEmpty, reason: w.word);
      expect(w.synonyms, isNot(contains(w.word)));
      expect(w.collocation, isNotEmpty, reason: w.word);
      expect(w.exampleSentence, matches(RegExp(r'^[^()]+[.?!] \([^()]+[.?!]\)$')), reason: w.word);
      expect(w.isStudied, isFalse);
    }
    expect(words.map((w) => w.word).toSet(), hasLength(words.length));
  });

  test('no wrong option fits as well as the answer, even over all sets', () {
    final byName = {for (final w in words) w.word: w};
    for (final mode in QuizMode.values) {
      for (final q in QuizGenerator.generate(words, mode: mode, count: words.length)) {
        final names = {q.word.word, ...q.word.synonyms};
        for (final option in q.options.where((o) => o != q.correctAnswer)) {
          final other = byName[option];
          expect(names, isNot(contains(option)), reason: q.word.word);
          if (other != null) {
            expect(names.intersection({other.word, ...other.synonyms}), isEmpty, reason: q.word.word);
          }
        }
      }
    }
  });

  test('every word can be asked in every question type', () {
    for (final set in catalog) {
      for (final mode in QuizMode.values) {
        final questions = QuizGenerator.generate(set.words, mode: mode, count: set.words.length);
        for (final q in questions) {
          expect(q.mode, mode, reason: q.word.word);
          expect(q.options.toSet(), hasLength(4), reason: q.word.word);
          if (mode == QuizMode.cloze) {
            expect(QuizGenerator.blank.allMatches(q.prompt), hasLength(1), reason: q.word.word);
          }
        }
      }
    }
  });
}
