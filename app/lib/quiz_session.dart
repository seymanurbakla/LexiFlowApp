import 'models.dart';
import 'quiz_generator.dart';
import 'srs_engine.dart';
import 'test_sentence.dart';

class QuizSession {
  QuizSession({required this.pool, required this.mode, this.sentences = const TestSentences()}) {
    _start(pool);
  }

  QuizSession._(this.pool, this.mode, this.sentences);

  /// Words the questions and the wrong options come from.
  List<Word> pool;
  final QuizMode mode;
  final TestSentences sentences;

  List<QuizQuestion> questions = [];
  List<Word> wrongWords = [];

  /// The chosen options, in the order of the questions. Never changed once given.
  List<String> answers = [];

  /// The question on screen: the first open one, or an answered one that is looked at again.
  int index = 0;
  int score = 0;
  bool isFinished = false;

  /// True while the missed words are asked again, right after their answers were shown.
  bool isRetry = false;

  QuizQuestion get question => questions[index];
  String? get selected => index < answers.length ? answers[index] : null;
  bool get isAnswered => selected != null;
  bool get isCorrect => selected == question.correctAnswer;
  bool get hasPrevious => index > 0;
  bool get isComplete => answers.length == questions.length;
  int get percent => questions.isEmpty ? 0 : score * 100 ~/ questions.length;

  /// Returns the updated word so it can be saved, or null if the question was already answered.
  Word? answer(String option) {
    if (isAnswered) return null;
    answers.add(option);
    final updated = SrsEngine.review(question.word, isKnown: isCorrect);
    isCorrect ? score++ : wrongWords.add(updated);
    pool = [for (final w in pool) w.id == updated.id ? updated : w];
    return updated;
  }

  /// Goes to the first open question from anywhere, or to the results if there is none.
  void next() {
    if (!isAnswered) return;
    if (isComplete) {
      isFinished = true;
    } else {
      index = answers.length;
    }
  }

  void previous() {
    if (hasPrevious) index--;
  }

  void restart() => _start(pool);

  void retryWrong() => _start(wrongWords, isRetry: true);

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'isRetry': isRetry,
    'pool': [for (final w in pool) w.id],
    'questions': [
      for (final (i, q) in questions.indexed)
        {
          'word': q.word.id,
          'mode': q.mode.name,
          'prompt': q.prompt,
          'options': q.options,
          'correctAnswer': q.correctAnswer,
          'optionNotes': q.optionNotes,
          ...?q.sentence?.toJson(),
          if (i < answers.length) 'answer': answers[i],
        },
    ],
  };

  /// Continues a saved test at its first open question, or at the results if there is none.
  /// Uses the words as they are now and skips the questions of deleted ones. Returns null if none is left.
  static QuizSession? fromJson(
    Map<String, dynamic> json,
    List<Word> words, [
    TestSentences sentences = const TestSentences(),
  ]) {
    final byId = {for (final w in words) w.id: w};
    final session = QuizSession._(
      [for (final id in json['pool'] as List) ?byId[id]],
      QuizMode.values.byName(json['mode'] as String),
      sentences,
    )..isRetry = json['isRetry'] == true;
    for (final saved in (json['questions'] as List).cast<Map<String, dynamic>>()) {
      final word = byId[saved['word']];
      if (word == null) continue;
      final question = QuizQuestion(
        word: word,
        mode: QuizMode.values.byName(saved['mode'] as String),
        prompt: saved['prompt'] as String,
        options: (saved['options'] as List).cast<String>().toList(),
        correctAnswer: saved['correctAnswer'] as String,
        optionNotes: (saved['optionNotes'] as Map).cast<String, String>(),
        sentence: sentences.restore(saved, word),
      );
      session.questions.add(question);
      if (saved['answer'] case final String answer) {
        session.answers.add(answer);
        answer == question.correctAnswer ? session.score++ : session.wrongWords.add(word);
      }
    }
    if (session.questions.isEmpty) return null;
    session.isFinished = session.isComplete;
    session.index = session.isFinished ? session.questions.length - 1 : session.answers.length;
    return session;
  }

  void _start(List<Word> words, {bool isRetry = false}) {
    this.isRetry = isRetry;
    questions = QuizGenerator.generate(words, mode: mode, distractorPool: pool, sentences: sentences);
    wrongWords = [];
    answers = [];
    index = 0;
    score = 0;
    isFinished = false;
  }
}
