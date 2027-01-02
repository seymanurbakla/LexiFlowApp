import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/models.dart';
import 'package:lexiflow/quiz_generator.dart';
import 'package:lexiflow/quiz_session.dart';
import 'package:lexiflow/test_sentence.dart';
import 'package:lexiflow/yds_catalog.dart';

void main() {
  final json = File('assets/yds_words.json').readAsStringSync();
  final catalog = parseYdsCatalog(json);
  final words = [for (final set in catalog) ...set.words];
  final sentences = parseTestSentences(json);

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

  test('every word has a complete test sentence of its own', () {
    final seen = <String>{for (final w in words) w.englishSentence};
    for (final w in words) {
      final sentence = sentences[w]!;
      expect(sentence.text, matches(RegExp(r'^[^()]+[.?!] \([^()]+[.?!]\)$')), reason: w.word);
      expect(seen.add(sentence.english), isTrue, reason: w.word);
      expect(
        QuizGenerator.blank.allMatches(QuizGenerator.maskWord(w.word, sentence.english)!),
        hasLength(1),
        reason: w.word,
      );
      expect(sentence.keyWords.length, inInclusiveRange(2, 3), reason: w.word);
      for (final MapEntry(key: word, value: meaning) in sentence.keyWords.entries) {
        expect(QuizGenerator.maskWord(word, sentence.english), isNotNull, reason: '${w.word}: $word');
        expect(word, isNot(w.word));
        expect(meaning.trim(), isNotEmpty, reason: '${w.word}: $word');
      }
    }
  });

  test('every word of a test sentence can be tapped, except articles, helper verbs and the answer', () {
    const skipped = {
      ...{'a', 'an', 'the', 'am', 'is', 'are', 'was', 'were', 'be', 'been', 'being'},
      ...{'do', 'does', 'did', 'done', 'doing', 'have', 'has', 'had', 'having', 'will'},
    };
    for (final w in words) {
      final sentence = sentences[w]!;
      final prompt = QuizGenerator.maskWord(w.word, sentence.english)!;
      final found = WordGloss.locate(prompt, sentence.glosses);
      expect(
        found.map((f) => f.$3),
        sentence.glosses,
        reason: '${w.word}: all are in the sentence, in order',
      );
      // The same words with the answer filled in.
      final answered = WordGloss.locate(QuizGenerator.coverWord(w.word, sentence.english), sentence.glosses);
      final shift = sentence.english.length - prompt.length;
      final blank = prompt.indexOf(QuizGenerator.blank);
      expect(answered.map((f) => f.$1), found.map((f) => f.$1 < blank ? f.$1 : f.$1 + shift), reason: w.word);
      for (final gloss in sentence.glosses) {
        expect(gloss.word.toLowerCase(), isNot(w.word), reason: w.word);
        expect(gloss.meaning.trim(), isNotEmpty, reason: '${w.word}: ${gloss.text}');
      }
      for (final token in RegExp("[A-Za-z]+(?:['-](?!s\\b)[A-Za-z]+)*").allMatches(prompt)) {
        // The s of "horse's" belongs to the word before it.
        final isGenitive = token[0] == 's' && prompt[token.start - 1] == "'";
        if (isGenitive || skipped.contains(token[0]!.toLowerCase())) continue;
        expect(
          found.any((f) => f.$1 <= token.start && token.end <= f.$2),
          isTrue,
          reason: '${w.word}: "${token[0]}" has no meaning',
        );
      }
    }
  });

  test('the parts of a sentence give the sentence again', () {
    for (final w in words) {
      final sentence = sentences[w]!;
      for (final (chunks, english) in [
        (sentence.chunks, sentence.english),
        (sentences.cardChunks(w), w.englishSentence),
      ]) {
        expect(chunks.map((c) => c.english).join(' '), english, reason: w.word);
        expect(chunks.length, inInclusiveRange(2, 5), reason: w.word);
        expect(chunks.map((c) => c.turkish.trim()), everyElement(isNotEmpty), reason: w.word);
      }
      expect(sentences.cardChunks(w.copyWith(exampleSentence: 'My own sentence.')), isEmpty);
    }
  });

  test('a word that is in a sentence twice gets the meaning of its own place', () {
    WordGloss gloss(String meaning) =>
        WordGloss(text: 'can', word: 'can', meaning: meaning, partOfSpeech: WordCategory.noun);
    final found = WordGloss.locate('You can open a can, you cannot eat it.', [
      gloss('-ebilmek'),
      gloss('kutu'),
    ]);
    expect(found.map((f) => (f.$1, f.$2, f.$3.meaning)), [(4, 7, '-ebilmek'), (15, 18, 'kutu')]);
  });

  test('fill-in-the-blank questions use the test sentence, also for words added earlier', () {
    final own = Word(
      word: 'zebra',
      meaning: 'zebra',
      exampleSentence: 'A zebra has stripes. (Zebra çizgilidir.)',
    );
    final verb = Word(
      word: 'Access',
      meaning: 'erişmek',
      partOfSpeech: WordCategory.verb,
      exampleSentence: 'You can access the file here. (Dosyaya buradan erişebilirsin.)',
    );
    final added = words.take(5).map((w) => Word.fromJson(w.toJson())).toList();
    List<QuizQuestion> ask(QuizMode mode) =>
        QuizGenerator.generate([...added, own, verb], mode: mode, sentences: sentences);
    for (final q in ask(QuizMode.cloze)) {
      if (added.contains(q.word)) {
        expect(q.sentence, same(sentences[q.word]));
        expect(q.prompt, QuizGenerator.maskWord(q.word.word, sentences[q.word]!.english));
      } else {
        // No test sentence, or one for another word type.
        expect(q.sentence, isNull);
        expect(q.prompt, QuizGenerator.maskWord(q.word.word, q.word.englishSentence));
      }
    }
    for (final mode in [QuizMode.synonym, QuizMode.meaning]) {
      expect(ask(mode).map((q) => q.sentence), everyElement(isNull));
    }
  });

  test('a continued test and its next round keep the test sentences', () {
    final session = QuizSession(pool: words.take(4).toList(), mode: QuizMode.cloze, sentences: sentences);
    final saved = jsonDecode(jsonEncode(session.toJson())) as Map<String, dynamic>;
    final restored = QuizSession.fromJson(saved, words, sentences)!;
    for (final (i, q) in restored.questions.indexed) {
      expect(q.sentence!.toJson(), session.questions[i].sentence!.toJson());
    }
    // Saved before the words could be tapped: the meanings are found again.
    expect(jsonEncode(saved), isNot(contains('testGlosses')));
    expect(restored.questions.map((q) => q.sentence!.glosses), everyElement(isNotEmpty));
    // A sentence that was changed in an update stays as it was asked, without meanings that may not fit.
    final question = (saved['questions'] as List).first as Map<String, dynamic>;
    question['testSentence'] = 'An older sentence. (Eski bir cümle.)';
    final changed = QuizSession.fromJson(saved, words, sentences)!.questions.first.sentence!;
    expect(changed.text, 'An older sentence. (Eski bir cümle.)');
    expect(changed.glosses, isEmpty);
    restored.restart();
    expect(restored.questions.map((q) => q.sentence), everyElement(isNotNull));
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
        final questions = QuizGenerator.generate(
          set.words,
          mode: mode,
          count: set.words.length,
          sentences: sentences,
        );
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
