import 'models.dart';
import 'settings.dart';
import 'test_sentence.dart';

enum QuizMode {
  cloze,
  synonym,

  /// Asked only when a word has no sentence or synonyms. Older unfinished tests may have it as their type.
  meaning;

  /// The types to choose from when a test starts.
  static const choices = [cloze, synonym];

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
    this.optionNotes = const {},
    this.sentence,
  });

  final Word word;
  final QuizMode mode;
  final String prompt;
  final List<String> options;
  final String correctAnswer;

  /// What each option means, for after the answer. An option without a known meaning is left out.
  final Map<String, String> optionNotes;

  /// The sentence in the prompt, if it is not the one on the card.
  final TestSentence? sentence;
}

/// An option and what it means.
typedef _Option = (String text, String note);

abstract final class QuizGenerator {
  static const blank = '________';

  static List<QuizQuestion> generate(
    List<Word> words, {
    required QuizMode mode,
    int count = 10,
    List<Word>? distractorPool,
    TestSentences sentences = const TestSentences(),
  }) {
    var pool = words;
    if (mode == QuizMode.synonym) {
      final withSynonyms = words.where((w) => _synonyms(w).isNotEmpty).toList();
      if (withSynonyms.isNotEmpty) pool = withSynonyms;
    }
    final others = distractorPool ?? words;
    return [for (final word in prioritize(pool).take(count)) _build(word, mode, others, sentences[word])];
  }

  static Set<String> _names(Word word) => {
    for (final name in [word.word, ..._synonyms(word)]) name.trim().toLowerCase(),
  };

  /// Studied words that are due first, then new words, then words that can wait. Random inside each group.
  static List<Word> prioritize(List<Word> words) {
    final now = DateTime.now();
    int group(Word w) => !w.isDue(now) ? 2 : (w.isStudied ? 0 : 1);
    final shuffled = [...words]..shuffle();
    return [for (var g = 0; g < 3; g++) ...shuffled.where((w) => group(w) == g)];
  }

  /// The word itself and the words linked to it by a synonym would also be right, so neither they nor their
  /// synonyms can be wrong options.
  static QuizQuestion _build(Word word, QuizMode mode, List<Word> words, TestSentence? sentence) {
    final names = _names(word);
    final pool = <Word>[];
    final close = {...names};
    for (final w in words) {
      final others = _names(w);
      if (w.id == word.id || names.intersection(others).isNotEmpty) {
        close.addAll(others);
      } else {
        pool.add(w);
      }
    }
    return switch (mode) {
      QuizMode.cloze => _cloze(word, pool, close, sentence) ?? _meaning(word, pool, close),
      QuizMode.synonym => _synonym(word, pool, close) ?? _meaning(word, pool, close),
      QuizMode.meaning => _meaning(word, pool, close),
    };
  }

  static QuizQuestion? _cloze(Word word, List<Word> pool, Set<String> close, TestSentence? sentence) {
    // Only the English part is shown, the translation would give the answer away.
    final masked = maskWord(word.word, sentence?.english ?? word.englishSentence);
    // Words without a test sentence use the one on the card.
    if (masked == null) return sentence == null ? null : _cloze(word, pool, close, null);
    return _question(
      word,
      QuizMode.cloze,
      masked,
      (word.word.trim().toLowerCase(), word.meaning),
      _wordOptions(word, pool),
      forbidden: close,
      sentence: sentence,
    );
  }

  static QuizQuestion? _synonym(Word word, List<Word> pool, Set<String> close) {
    final synonyms = _synonyms(word);
    if (synonyms.isEmpty) return null;
    return _question(
      word,
      QuizMode.synonym,
      L(
        '"${word.word}" kelimesinin YDS\'de en yakın eş anlamlısı aşağıdakilerden hangisidir?',
        'Which of the following is the closest synonym of "${word.word}"?',
      ),
      (([...synonyms]..shuffle()).first, word.meaning),
      [
        [
          for (final w in pool)
            for (final text in [..._synonyms(w), w.word]) (text, w.meaning),
        ],
        _fallbackOptions(word),
      ],
      forbidden: close,
    );
  }

  /// Gives the Turkish meaning and asks for the English word, the other way around than the cards.
  static QuizQuestion _meaning(Word word, List<Word> pool, Set<String> close) {
    final senses = _senses(word.meaning);
    return _question(
      word,
      QuizMode.meaning,
      L(
        'Türkçe anlamı "${word.meaning}" olan kelime aşağıdakilerden hangisidir?',
        'Which word means "${word.meaning}"?',
      ),
      (word.word.trim().toLowerCase(), word.meaning),
      [
        // A word with the same Turkish meaning would also be right.
        for (final source in _wordOptions(word, pool))
          [
            for (final option in source)
              if (_senses(option.$2).intersection(senses).isEmpty) option,
          ],
      ],
      forbidden: close,
    );
  }

  /// The separate meanings in "sürdürmek, korumak".
  static Set<String> _senses(String meaning) => {
    for (final part in meaning.toLowerCase().split(RegExp('[,;]')))
      if (part.trim().isNotEmpty) part.trim(),
  };

  /// Other words to choose from, the ones of the same type first. All lowercase, so capital letters do not
  /// give the answer away.
  static List<List<_Option>> _wordOptions(Word word, List<Word> pool) {
    _Option option(Word w) => (w.word.trim().toLowerCase(), w.meaning);
    return [
      [
        for (final w in pool)
          if (w.partOfSpeech == word.partOfSpeech) option(w),
      ],
      _fallbackOptions(word),
      pool.map(option).toList(),
    ];
  }

  static List<_Option> _fallbackOptions(Word word) => [
    for (final entry in _fallbackWords[word.partOfSpeech]!.entries) (entry.key, entry.value),
  ];

  /// The answer plus three different wrong options, taken from the first source that still has some.
  static QuizQuestion _question(
    Word word,
    QuizMode mode,
    String prompt,
    _Option answer,
    List<List<_Option>> sources, {
    Set<String> forbidden = const {},
    TestSentence? sentence,
  }) {
    final seen = {answer.$1.trim().toLowerCase(), ...forbidden};
    final options = [answer];
    for (final source in sources) {
      for (final item in [...source]..shuffle()) {
        if (options.length == 4) break;
        if (item.$1.trim().isNotEmpty && seen.add(item.$1.trim().toLowerCase())) options.add(item);
      }
    }
    options.shuffle();
    return QuizQuestion(
      word: word,
      mode: mode,
      prompt: prompt,
      correctAnswer: answer.$1,
      sentence: sentence,
      options: [for (final (text, _) in options) text],
      optionNotes: {
        for (final (text, note) in options)
          if (note.trim().isNotEmpty) text: note.trim(),
      },
    );
  }

  static List<String> _synonyms(Word word) => [
    for (final s in word.synonyms)
      if (s.trim().isNotEmpty) s.trim(),
  ];

  /// Replaces the word, including its common inflected forms, with a blank.
  /// Returns null when the sentence does not contain it.
  static String? maskWord(String target, String sentence) => _find(target, sentence, (match) => blank);

  /// The sentence with [target] covered by characters no word has, so every other word stays where it was.
  static String coverWord(String target, String sentence) =>
      _find(target, sentence, (match) => '\u0000' * match[0]!.length) ?? sentence;

  static String? _find(String target, String sentence, String Function(Match) replace) {
    final parts = target.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    final rest = parts.skip(1).map(RegExp.escape).join(r'\s+');
    final all = parts.map(RegExp.escape).join(r'\s+');
    final patterns = parts.length == 1
        ? ['\\b${_stemPattern(parts.first)}(?:s|es|ies|d|ed|ied|ing|ly|er|est)?\\b']
        : ['\\b${_firstWordPattern(parts.first)}\\s+$rest\\b', '\\b$all(?:s|es|ed|d|ing)?\\b'];
    for (final pattern in patterns) {
      final regex = RegExp(pattern, caseSensitive: false);
      if (regex.hasMatch(sentence)) return sentence.replaceAllMapped(regex, replace);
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

  /// Wrong options for small sets, with their meanings.
  static const _fallbackWords = {
    WordCategory.verb: {
      'undermine': 'zayıflatmak, baltalamak',
      'exacerbate': 'kötüleştirmek, şiddetlendirmek',
      'foster': 'teşvik etmek, geliştirmek',
      'implement': 'uygulamak, yürürlüğe koymak',
      'scrutinize': 'dikkatle incelemek',
      'hinder': 'engellemek, zorlaştırmak',
      'reinforce': 'güçlendirmek, pekiştirmek',
      'alleviate': 'hafifletmek',
    },
    WordCategory.noun: {
      'ambiguity': 'belirsizlik, çift anlamlılık',
      'incentive': 'teşvik',
      'consensus': 'görüş birliği',
      'deficit': 'açık, eksiklik',
      'precaution': 'önlem, tedbir',
      'constraint': 'kısıtlama',
      'ramification': '(istenmeyen) sonuç',
      'fluctuation': 'dalgalanma',
    },
    WordCategory.adjective: {
      'inevitable': 'kaçınılmaz',
      'plausible': 'akla yatkın',
      'detrimental': 'zararlı',
      'profound': 'derin, köklü',
      'redundant': 'gereksiz, fazla',
      'susceptible': 'yatkın, kolay etkilenen',
      'ambiguous': 'belirsiz, iki anlamlı',
      'resilient': 'dayanıklı, çabuk toparlanan',
    },
    WordCategory.adverb: {
      'simultaneously': 'aynı anda',
      'exclusively': 'yalnızca, sadece',
      'predominantly': 'ağırlıklı olarak, çoğunlukla',
      'inadvertently': 'istemeden, yanlışlıkla',
      'reluctantly': 'isteksizce',
      'consequently': 'sonuç olarak',
      'merely': 'yalnızca, sadece',
      'virtually': 'neredeyse, hemen hemen',
    },
    WordCategory.phrasalVerb: {
      'account for': 'açıklamak; (oran) oluşturmak',
      'stem from': '-den kaynaklanmak',
      'call for': 'talep etmek, gerektirmek',
      'rule out': 'olasılık dışı bırakmak',
      'cope with': 'başa çıkmak',
      'put forward': 'öne sürmek',
      'carry out': 'gerçekleştirmek, yürütmek',
      'give rise to': 'yol açmak',
    },
    WordCategory.conjunction: {
      'nevertheless': 'yine de, buna rağmen',
      'whereas': 'oysa, -iken',
      'furthermore': 'ayrıca, üstelik',
      'provided that': '-mesi şartıyla',
      'albeit': 'her ne kadar, -e rağmen',
      'consequently': 'sonuç olarak',
      'nonetheless': 'yine de, bununla birlikte',
      'inasmuch as': '-dığı için, -dığı ölçüde',
    },
    WordCategory.preposition: {
      'regardless of': '-e bakılmaksızın',
      'in terms of': 'bakımından, açısından',
      'by means of': 'aracılığıyla, yoluyla',
      'on behalf of': 'adına',
      'prior to': '-den önce',
      'in accordance with': '-e uygun olarak',
      'apart from': '-den başka, dışında',
      'owing to': '-den dolayı, nedeniyle',
    },
  };
}
