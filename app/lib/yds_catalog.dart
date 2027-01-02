import 'dart:convert';

import 'models.dart';
import 'settings.dart';
import 'test_sentence.dart';

enum YdsLevel {
  basic,
  intermediate,
  advanced;

  String get title => switch (this) {
    basic => L('Temel', 'Basic'),
    intermediate => L('Orta', 'Intermediate'),
    advanced => L('İleri', 'Advanced'),
  };
}

/// One ready-made set. Its words are copied into the user's sets, never studied from here.
class YdsSet {
  const YdsSet({required this.level, required this.number, required this.words});

  final YdsLevel level;

  /// Position inside the level, starting at 1.
  final int number;
  final List<Word> words;

  String get title => 'YDS ${level.title} $number';
}

/// The ready-made word with this spelling, ignoring capital letters and spaces around it.
Word? findYdsWord(List<YdsSet> catalog, String text) {
  final name = text.trim().toLowerCase();
  if (name.isEmpty) return null;
  for (final set in catalog) {
    for (final word in set.words) {
      if (word.word == name) return word;
    }
  }
  return null;
}

/// Reads the test sentences from the same list.
TestSentences parseTestSentences(String json) => TestSentences({
  for (final set in (jsonDecode(json) as List).cast<Map<String, dynamic>>())
    for (final word in (set['words'] as List).cast<Map<String, dynamic>>())
      TestSentences.keyOf(Word.fromJson(word)): ?TestSentence.fromJson(word),
});

/// Reads the word list that ships inside the app.
List<YdsSet> parseYdsCatalog(String json) {
  final counts = <YdsLevel, int>{};
  return [
    for (final set in (jsonDecode(json) as List).cast<Map<String, dynamic>>())
      () {
        final level = YdsLevel.values.byName(set['level'] as String);
        return YdsSet(
          level: level,
          number: counts[level] = (counts[level] ?? 0) + 1,
          words: [for (final word in set['words'] as List) Word.fromJson(word as Map<String, dynamic>)],
        );
      }(),
  ];
}
