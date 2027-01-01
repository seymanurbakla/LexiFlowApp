import 'models.dart';
import 'settings.dart';

enum QuizMode {
  cloze,
  synonym,
  meaning;

  String get title => switch (this) {
    cloze => L('Boşluk Doldurma', 'Cloze Test'),
    synonym => L('Eş Anlam', 'Synonyms'),
    meaning => L('Anlam', 'Meaning'),
  };
}

class QuizQuestion {
  const QuizQuestion({
    required this.word,
    required this.mode,
    required this.prompt,
    required this.options,
    required this.correctAnswer,
  });

  final Word word;
  final QuizMode mode;
  final String prompt;
  final List<String> options;
  final String correctAnswer;
}

abstract final class QuizGenerator {
  static const blank = '________';

  static List<QuizQuestion> generate(
    List<Word> words, {
    required QuizMode mode,
    int count = 10,
    List<Word>? distractorPool,
  }) {
    var pool = words;
    if (mode == QuizMode.synonym) {
      final withSynonyms = words.where((w) => _synonyms(w).isNotEmpty).toList();
      if (withSynonyms.isNotEmpty) pool = withSynonyms;
    }
    final others = distractorPool ?? words;
    return [
      for (final word in prioritize(pool).take(count))
        _build(word, mode, [
          for (final w in others)
            if (!_sharesMeaning(word, w)) w,
        ]),
    ];
  }

  /// True for the word itself and for words linked to it by a synonym. As a wrong option they would also be right.
  static bool _sharesMeaning(Word a, Word b) {
    Set<String> names(Word w) => {
      for (final name in [w.word, ..._synonyms(w)]) name.trim().toLowerCase(),
    };
    return a.id == b.id || names(a).intersection(names(b)).isNotEmpty;
  }

  /// Studied words that are due first, then new words, then words that can wait. Random inside each group.
  static List<Word> prioritize(List<Word> words) {
    final now = DateTime.now();
    int group(Word w) => !w.isDue(now) ? 2 : (w.isStudied ? 0 : 1);
    final shuffled = [...words]..shuffle();
    return [for (var g = 0; g < 3; g++) ...shuffled.where((w) => group(w) == g)];
  }

  static QuizQuestion _build(Word word, QuizMode mode, List<Word> pool) => switch (mode) {
    QuizMode.cloze => _cloze(word, pool) ?? _meaning(word, pool),
    QuizMode.synonym => _synonym(word, pool) ?? _meaning(word, pool),
    QuizMode.meaning => _meaning(word, pool),
  };

  static QuizQuestion? _cloze(Word word, List<Word> pool) {
    // Only the English part is shown, the translation would give the answer away.
    final masked = maskWord(word.word, word.englishSentence);
    if (masked == null) return null;
    // Every option is lowercase, so capital letters do not give the answer away.
    final answer = word.word.trim().toLowerCase();
    String lower(Word w) => w.word.trim().toLowerCase();
    return QuizQuestion(
      word: word,
      mode: QuizMode.cloze,
      prompt: masked,
      correctAnswer: answer,
      options: _options(answer, [
        [
          for (final w in pool)
            if (w.partOfSpeech == word.partOfSpeech) lower(w),
        ],
        _fallbackWords[word.partOfSpeech]!,
        [for (final w in pool) lower(w)],
      ], forbidden: _synonyms(word)),
    );
  }

  static QuizQuestion? _synonym(Word word, List<Word> pool) {
    final synonyms = _synonyms(word);
    if (synonyms.isEmpty) return null;
    final answer = ([...synonyms]..shuffle()).first;
    return QuizQuestion(
      word: word,
      mode: QuizMode.synonym,
      prompt: L(
        '"${word.word}" kelimesinin YDS\'de en yakın eş anlamlısı aşağıdakilerden hangisidir?',
        'Which of the following is the closest synonym of "${word.word}"?',
      ),
      correctAnswer: answer,
      options: _options(
        answer,
        [
          [
            for (final w in pool) ...[..._synonyms(w), w.word],
          ],
          _fallbackWords[word.partOfSpeech]!,
        ],
        forbidden: [word.word, ...synonyms],
      ),
    );
  }

  static QuizQuestion _meaning(Word word, List<Word> pool) => QuizQuestion(
    word: word,
    mode: QuizMode.meaning,
    prompt: L(
      '"${word.word}" kelimesinin Türkçe karşılığı aşağıdakilerden hangisidir?',
      'What is the meaning of "${word.word}"?',
    ),
    correctAnswer: word.meaning,
    options: _options(word.meaning, [
      [for (final w in pool) w.meaning],
      _fallbackMeanings,
    ]),
  );

  /// The answer plus three different wrong options, taken from the first source that still has some.
  static List<String> _options(
    String answer,
    List<List<String>> sources, {
    List<String> forbidden = const [],
  }) {
    final seen = {answer.toLowerCase(), for (final f in forbidden) f.toLowerCase()};
    final wrong = <String>[];
    for (final source in sources) {
      for (final item in [...source]..shuffle()) {
        if (wrong.length == 3) break;
        if (item.trim().isNotEmpty && seen.add(item.toLowerCase())) wrong.add(item);
      }
    }
    return [answer, ...wrong]..shuffle();
  }

  static List<String> _synonyms(Word word) => [
    for (final s in word.synonyms)
      if (s.trim().isNotEmpty) s.trim(),
  ];

  /// Replaces the word, including its common inflected forms, with a blank.
  /// Returns null when the sentence does not contain it.
  static String? maskWord(String target, String sentence) {
    final parts = target.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    final rest = parts.skip(1).map(RegExp.escape).join(r'\s+');
    final all = parts.map(RegExp.escape).join(r'\s+');
    final patterns = parts.length == 1
        ? ['\\b${_stemPattern(parts.first)}(?:s|es|ies|d|ed|ied|ing|ly|er|est)?\\b']
        : ['\\b${_firstWordPattern(parts.first)}\\s+$rest\\b', '\\b$all(?:s|es|ed|d|ing)?\\b'];
    for (final pattern in patterns) {
      final regex = RegExp(pattern, caseSensitive: false);
      if (regex.hasMatch(sentence)) return sentence.replaceAll(regex, blank);
    }
    return null;
  }

  static String _stemPattern(String word) {
    final lower = word.toLowerCase();
    final cut = lower.length > 4 && (lower.endsWith('e') || lower.endsWith('y'));
    final stem = cut ? word.substring(0, word.length - 1) : word;
    return '(?:${RegExp.escape(word)}|${RegExp.escape(stem)})';
  }

  static String _firstWordPattern(String verb) {
    final forms = _irregular[verb.toLowerCase()];
    return forms != null ? '(?:$forms)' : '${_stemPattern(verb)}(?:s|es|ies|d|ed|ied|ing)?';
  }

  static const _irregular = {
    'bring': 'bring|brings|brought|bringing',
    'take': 'take|takes|took|taken|taking',
    'give': 'give|gives|gave|given|giving',
    'come': 'come|comes|came|coming',
    'go': 'go|goes|went|gone|going',
    'make': 'make|makes|made|making',
    'put': 'put|puts|putting',
    'set': 'set|sets|setting',
    'get': 'get|gets|got|gotten|getting',
    'keep': 'keep|keeps|kept|keeping',
    'break': 'break|breaks|broke|broken|breaking',
    'run': 'run|runs|ran|running',
    'fall': 'fall|falls|fell|fallen|falling',
    'hold': 'hold|holds|held|holding',
    'stand': 'stand|stands|stood|standing',
    'lead': 'lead|leads|led|leading',
  };

  /// Wrong options for small sets.
  static const _fallbackWords = {
    WordCategory.verb: [
      'undermine',
      'exacerbate',
      'foster',
      'implement',
      'scrutinize',
      'hinder',
      'reinforce',
      'alleviate',
    ],
    WordCategory.noun: [
      'ambiguity',
      'incentive',
      'consensus',
      'deficit',
      'precaution',
      'constraint',
      'ramification',
      'fluctuation',
    ],
    WordCategory.adjective: [
      'inevitable',
      'plausible',
      'detrimental',
      'profound',
      'redundant',
      'susceptible',
      'ambiguous',
      'resilient',
    ],
    WordCategory.adverb: [
      'simultaneously',
      'exclusively',
      'predominantly',
      'inadvertently',
      'reluctantly',
      'consequently',
      'merely',
      'virtually',
    ],
    WordCategory.phrasalVerb: [
      'account for',
      'stem from',
      'call for',
      'rule out',
      'cope with',
      'put forward',
      'carry out',
      'give rise to',
    ],
    WordCategory.conjunction: [
      'nevertheless',
      'whereas',
      'furthermore',
      'provided that',
      'albeit',
      'consequently',
      'nonetheless',
      'inasmuch as',
    ],
    WordCategory.preposition: [
      'regardless of',
      'in terms of',
      'by means of',
      'on behalf of',
      'prior to',
      'in accordance with',
      'apart from',
      'owing to',
    ],
  };

  static const _fallbackMeanings = [
    'Göz ardı etmek, ihmal etmek',
    'Kapsamlı bir şekilde incelemek',
    'Önemli ölçüde katkıda bulunmak',
    'Beklenmedik sonuçlara yol açmak',
    'Karşılıklı mutabakat sağlamak',
    'Kalıcı etkiler bırakmak',
    'Belirsizliği ortadan kaldırmak',
    'Geçici olarak askıya almak',
  ];
}
