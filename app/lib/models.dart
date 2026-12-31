import 'dart:math';

import 'settings.dart';

enum WordCategory {
  verb,
  noun,
  adjective,
  adverb,
  phrasalVerb,
  conjunction,
  preposition;

  String get displayName => switch (this) {
    verb => L('Fiil', 'Verb'),
    noun => L('İsim', 'Noun'),
    adjective => L('Sıfat', 'Adjective'),
    adverb => L('Zarf', 'Adverb'),
    phrasalVerb => L('Öbek Fiil', 'Phrasal Verb'),
    conjunction => L('Bağlaç', 'Conjunction'),
    preposition => L('Edat', 'Preposition'),
  };

  /// Accepts the short forms that older backups may contain.
  static WordCategory parse(Object? raw) => switch (raw?.toString().trim().toLowerCase()) {
    'verb' || 'v' || 'v.' => verb,
    'adjective' || 'adj' || 'adj.' => adjective,
    'adverb' || 'adv' || 'adv.' => adverb,
    'phrasalverb' || 'phrasal_verb' || 'phrasal verb' || 'phr. v.' || 'phr' => phrasalVerb,
    'conjunction' || 'conj' || 'conj.' => conjunction,
    'preposition' || 'prep' || 'prep.' => preposition,
    _ => noun,
  };
}

class Word {
  Word({
    String? id,
    required this.word,
    required this.meaning,
    this.exampleSentence = '',
    this.isKnown = false,
    this.partOfSpeech = WordCategory.noun,
    this.synonyms = const [],
    this.collocation,
    int masteryLevel = 0,
    DateTime? nextReviewDate,
    int wrongCount = 0,
  }) : id = id ?? newId(),
       masteryLevel = masteryLevel.clamp(0, 5),
       wrongCount = max(wrongCount, 0),
       nextReviewDate = nextReviewDate ?? DateTime.now();

  final String id;
  final String word;
  final String meaning;
  final String exampleSentence;
  final bool isKnown;
  final WordCategory partOfSpeech;
  final List<String> synonyms;
  final String? collocation;
  final int masteryLevel;
  final DateTime nextReviewDate;
  final int wrongCount;

  /// Missed often and not learned since. The count stays, so a new miss brings the word back.
  bool get isHard => wrongCount >= 3 && masteryLevel < 3;

  bool get isStudied => isKnown || masteryLevel > 0 || wrongCount > 0;

  bool isDue(DateTime now) => !nextReviewDate.isAfter(now);

  /// The example without its Turkish translation in parentheses.
  String get englishSentence => exampleSentence.split(' (').first.trim();

  /// A separate copy with its own id and no progress.
  Word asNew() => Word(
    word: word,
    meaning: meaning,
    exampleSentence: exampleSentence,
    partOfSpeech: partOfSpeech,
    synonyms: synonyms,
    collocation: collocation,
  );

  Word copyWith({
    String? word,
    String? meaning,
    String? exampleSentence,
    bool? isKnown,
    WordCategory? partOfSpeech,
    List<String>? synonyms,
    String? Function()? collocation,
    int? masteryLevel,
    DateTime? nextReviewDate,
    int? wrongCount,
  }) => Word(
    id: id,
    word: word ?? this.word,
    meaning: meaning ?? this.meaning,
    exampleSentence: exampleSentence ?? this.exampleSentence,
    isKnown: isKnown ?? this.isKnown,
    partOfSpeech: partOfSpeech ?? this.partOfSpeech,
    synonyms: synonyms ?? this.synonyms,
    collocation: collocation == null ? this.collocation : collocation(),
    masteryLevel: masteryLevel ?? this.masteryLevel,
    nextReviewDate: nextReviewDate ?? this.nextReviewDate,
    wrongCount: wrongCount ?? this.wrongCount,
  );

  /// Reads the same JSON the first iOS version wrote. Fields added later may be missing.
  factory Word.fromJson(Map<String, dynamic> json) {
    final known = json['isKnown'] as bool?;
    final level = (json['masteryLevel'] as num?)?.toInt() ?? (known == true ? 1 : 0);
    final date = json['nextReviewDate'] as num?;
    return Word(
      id: json['id'] as String?,
      word: json['word'] as String? ?? '',
      meaning: json['meaning'] as String? ?? '',
      exampleSentence: json['exampleSentence'] as String? ?? '',
      isKnown: known ?? level > 0,
      partOfSpeech: WordCategory.parse(json['partOfSpeech']),
      synonyms: (json['synonyms'] as List?)?.cast<String>().toList() ?? const [],
      collocation: json['collocation'] as String?,
      masteryLevel: level,
      nextReviewDate: date == null ? null : _dateFromSwift(date),
      wrongCount: (json['wrongCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'word': word,
    'meaning': meaning,
    'exampleSentence': exampleSentence,
    'isKnown': isKnown,
    'partOfSpeech': partOfSpeech.name,
    'synonyms': synonyms,
    if (collocation != null) 'collocation': collocation,
    'masteryLevel': masteryLevel,
    'nextReviewDate': _dateToSwift(nextReviewDate),
    'wrongCount': wrongCount,
  };
}

class StudySet {
  StudySet({String? id, required this.title, this.cards = const []}) : id = id ?? newId();

  final String id;
  final String title;
  final List<Word> cards;

  StudySet copyWith({String? title, List<Word>? cards}) =>
      StudySet(id: id, title: title ?? this.title, cards: cards ?? this.cards);

  factory StudySet.fromJson(Map<String, dynamic> json) => StudySet(
    id: json['id'] as String,
    title: json['title'] as String,
    cards: [for (final card in json['cards'] as List) Word.fromJson(card as Map<String, dynamic>)],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'cards': [for (final card in cards) card.toJson()],
  };
}

/// Swift saves dates as seconds since 1 January 2001 UTC. Keeping that format keeps old files readable.
final _swiftEpoch = DateTime.utc(2001).microsecondsSinceEpoch;

DateTime _dateFromSwift(num seconds) =>
    DateTime.fromMicrosecondsSinceEpoch(_swiftEpoch + (seconds * 1000000).round());

double _dateToSwift(DateTime date) => (date.microsecondsSinceEpoch - _swiftEpoch) / 1000000;

final _random = Random.secure();

/// Random UUID (version 4) in the uppercase form Swift uses.
String newId() {
  final bytes = List.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
