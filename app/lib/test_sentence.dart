import 'models.dart';

/// A second sentence for a ready-made word, shown only in tests so that the card cannot give the answer away.
class TestSentence {
  const TestSentence({required this.text, required this.keyWords});

  static TestSentence? fromJson(Map<String, dynamic> json) => switch (json) {
    {'testSentence': final String text, 'keyWords': final Map<dynamic, dynamic> keyWords} => TestSentence(
      text: text,
      keyWords: keyWords.cast<String, String>(),
    ),
    _ => null,
  };

  /// English, then the Turkish translation in parentheses.
  final String text;

  /// Important words in the sentence and what they mean.
  final Map<String, String> keyWords;

  String get english => text.split(' (').first.trim();

  Map<String, dynamic> toJson() => {'testSentence': text, 'keyWords': keyWords};
}

/// Test sentences by word. They are looked up instead of copied, so words already in a set use them too.
class TestSentences {
  const TestSentences([this._byWord = const {}]);

  final Map<(String, WordCategory), TestSentence> _byWord;

  /// The word type must match as well, because the sentence uses the word in that role.
  static (String, WordCategory) keyOf(Word word) => (word.word.trim().toLowerCase(), word.partOfSpeech);

  TestSentence? operator [](Word word) => _byWord[keyOf(word)];
}
