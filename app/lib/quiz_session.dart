import 'models.dart';
import 'quiz_generator.dart';
import 'srs_engine.dart';

class QuizSession {
  QuizSession({required this.pool, required this.mode}) {
    _start(pool);
  }

  /// Words the questions and the wrong options come from.
  List<Word> pool;
  final QuizMode mode;

  List<QuizQuestion> questions = [];
  List<Word> wrongWords = [];
  int index = 0;
  int score = 0;
  String? selected;
  bool isFinished = false;

  QuizQuestion get question => questions[index];
  bool get isAnswered => selected != null;
  bool get isCorrect => selected == question.correctAnswer;
  bool get isLast => index + 1 == questions.length;
  int get percent => questions.isEmpty ? 0 : score * 100 ~/ questions.length;

  /// Returns the updated word so it can be saved, or null if the question was already answered.
  Word? answer(String option) {
    if (isAnswered) return null;
    selected = option;
    final updated = SrsEngine.review(question.word, isKnown: isCorrect);
    isCorrect ? score++ : wrongWords.add(updated);
    pool = [for (final w in pool) w.id == updated.id ? updated : w];
    return updated;
  }

  void next() {
    if (!isAnswered) return;
    if (isLast) {
      isFinished = true;
    } else {
      index++;
      selected = null;
    }
  }

  void restart() => _start(pool);

  void retryWrong() => _start(wrongWords);

  void _start(List<Word> words) {
    questions = QuizGenerator.generate(words, mode: mode, distractorPool: pool);
    wrongWords = [];
    index = 0;
    score = 0;
    selected = null;
    isFinished = false;
  }
}
