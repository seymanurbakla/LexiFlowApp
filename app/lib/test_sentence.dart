import 'models.dart';
import 'settings.dart';

/// A word or phrase in a sentence and what it means there.
class WordGloss {
  const WordGloss({
    required this.text,
    required this.word,
    required this.meaning,
    required this.partOfSpeech,
    this.isPronoun = false,
  });

  factory WordGloss.fromJson(Map<String, dynamic> json) => WordGloss(
    text: json['text'] as String,
    word: json['word'] as String,
    meaning: json['meaning'] as String,
    partOfSpeech: WordCategory.parse(json['partOfSpeech']),
    isPronoun: json['partOfSpeech'] == 'pronoun',
  );

  /// As it is written in the sentence.
  final String text;

  /// As it is written in a dictionary.
  final String word;
  final String meaning;
  final WordCategory partOfSpeech;

  /// Sets have no pronoun type, so a pronoun is saved as a noun but still shown as what it is.
  final bool isPronoun;

  String get typeName => isPronoun ? L('Zamir', 'Pronoun') : partOfSpeech.displayName;

  /// Where each gloss is in [sentence]. They are in the order of the sentence, so a word that is there twice
  /// gets the right one.
  static List<(int start, int end, WordGloss gloss)> locate(String sentence, List<WordGloss> glosses) {
    final found = <(int, int, WordGloss)>[];
    var from = 0;
    for (final gloss in glosses) {
      final word = RegExp('(?<![A-Za-z])${RegExp.escape(gloss.text)}(?![A-Za-z])');
      final match = word.allMatches(sentence, from).firstOrNull;
      if (match == null) continue;
      found.add((match.start, match.end, gloss));
      from = match.end;
    }
    return found;
  }
}

/// A few words of a sentence that belong together, and their translation.
class SentenceChunk {
  const SentenceChunk({required this.english, required this.turkish});

  static List<SentenceChunk> listFrom(Object? json) => [
    for (final chunk in json as List? ?? const [])
      SentenceChunk(english: chunk['en'] as String, turkish: chunk['tr'] as String),
  ];

  final String english;
  final String turkish;
}

/// A second sentence for a ready-made word, shown only in tests so that the card cannot give the answer away.
class TestSentence {
  const TestSentence({
    required this.text,
    required this.keyWords,
    this.glosses = const [],
    this.chunks = const [],
    this.cardText = '',
    this.cardChunks = const [],
  });

  static TestSentence? fromJson(Map<String, dynamic> json) => switch (json) {
    {'testSentence': final String text, 'keyWords': final Map<dynamic, dynamic> keyWords} => TestSentence(
      text: text,
      keyWords: keyWords.cast<String, String>(),
      glosses: [
        for (final gloss in json['testGlosses'] as List? ?? const [])
          WordGloss.fromJson(gloss as Map<String, dynamic>),
      ],
      chunks: SentenceChunk.listFrom(json['testChunks']),
      cardText: json['exampleSentence'] as String? ?? '',
      cardChunks: SentenceChunk.listFrom(json['exampleChunks']),
    ),
    _ => null,
  };

  /// English, then the Turkish translation in parentheses.
  final String text;

  /// Important words in the sentence and what they mean. Not shown any more, [glosses] took their place.
  final Map<String, String> keyWords;

  /// The words that can be tapped, in the order of the sentence. The word of the question is not one of them.
  final List<WordGloss> glosses;

  /// The sentence in parts with their translations. Joined with spaces they give [english] again.
  final List<SentenceChunk> chunks;

  /// The ready-made sentence of the card and its parts.
  final String cardText;
  final List<SentenceChunk> cardChunks;

  String get english => text.split(' (').first.trim();

  /// For an open test. The glosses are looked up again when it is continued.
  Map<String, dynamic> toJson() => {'testSentence': text, 'keyWords': keyWords};
}

/// Test sentences by word. They are looked up instead of copied, so words already in a set use them too.
class TestSentences {
  const TestSentences([this._byWord = const {}]);

  final Map<(String, WordCategory), TestSentence> _byWord;

  /// The word type must match as well, because the sentence uses the word in that role.
  static (String, WordCategory) keyOf(Word word) => (word.word.trim().toLowerCase(), word.partOfSpeech);

  TestSentence? operator [](Word word) => _byWord[keyOf(word)];

  /// The parts of the sentence on the card, unless the user has changed that sentence.
  List<SentenceChunk> cardChunks(Word word) {
    final ready = this[word];
    return ready != null && ready.cardText == word.exampleSentence ? ready.cardChunks : const [];
  }

  /// The sentence of a saved question, with everything known about it now unless it was changed since.
  TestSentence? restore(Map<String, dynamic> json, Word word) {
    final saved = TestSentence.fromJson(json);
    final current = this[word];
    return saved != null && saved.text == current?.text ? current : saved;
  }
}
