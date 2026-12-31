import 'models.dart';

/// Fixed-interval (Leitner) review: a right answer moves a word up one level, a wrong one back to 0.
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

  /// Words whose review date has come, most missed first.
  static List<Word> dueWords(Iterable<Word> words, {DateTime? now}) {
    final date = now ?? DateTime.now();
    return words.where((w) => !w.nextReviewDate.isAfter(date)).toList()..sort((a, b) {
      final byWrong = b.wrongCount.compareTo(a.wrongCount);
      return byWrong != 0 ? byWrong : a.nextReviewDate.compareTo(b.nextReviewDate);
    });
  }
}
