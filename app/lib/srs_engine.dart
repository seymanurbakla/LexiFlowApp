import 'models.dart';

/// Fixed-interval (Leitner) review: a right answer moves a due word up one level, a wrong one goes back to 0.
abstract final class SrsEngine {
  static const _intervalDays = [0, 1, 3, 7, 14, 30];

  static Word review(Word word, {required bool isKnown, DateTime? now}) {
    final date = now ?? DateTime.now();
    if (!isKnown) {
      return word.copyWith(
        masteryLevel: 0,
        wrongCount: word.wrongCount + 1,
        isKnown: false,
        nextReviewDate: date,
      );
    }
    // Practising early is fine, but only a due word can move up.
    if (!word.isDue(date)) return word;
    final level = (word.masteryLevel + 1).clamp(0, 5);
    return word.copyWith(
      masteryLevel: level,
      isKnown: true,
      // Calendar days, so the time of day stays the same across a clock change.
      nextReviewDate: DateTime(
        date.year,
        date.month,
        date.day + _intervalDays[level],
        date.hour,
        date.minute,
        date.second,
        date.millisecond,
        date.microsecond,
      ),
    );
  }

  /// All due reviews, then at most [newLimit] words that were never studied, picked at random.
  static List<Word> studyWords(Iterable<Word> words, {required int newLimit, DateTime? now}) {
    final due = dueWords(words, now: now);
    final fresh = due.where((w) => !w.isStudied).toList()..shuffle();
    return [...due.where((w) => w.isStudied), ...fresh.take(newLimit)];
  }

  /// Words whose review date has come, most missed first.
  static List<Word> dueWords(Iterable<Word> words, {DateTime? now}) {
    final date = now ?? DateTime.now();
    return words.where((w) => w.isDue(date)).toList()..sort((a, b) {
      final byWrong = b.wrongCount.compareTo(a.wrongCount);
      return byWrong != 0 ? byWrong : a.nextReviewDate.compareTo(b.nextReviewDate);
    });
  }
}
