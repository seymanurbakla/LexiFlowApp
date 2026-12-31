import 'models.dart';
import 'srs_engine.dart';

/// Shows the due words in rounds. Missed words come back in the next round until they are known.
class FlashcardSession {
  FlashcardSession(this._words) {
    _nextRound();
  }

  List<Word> _words;
  List<Word> _round = [];
  int _index = 0;
  int known = 0;
  int unknown = 0;

  bool get isFinished => _round.isEmpty;
  Word? get current => isFinished ? null : _round[_index];
  int get position => _index + 1;
  int get roundLength => _round.length;

  /// Records the answer, moves on and returns the updated word so it can be saved.
  Word answer({required bool isKnown}) {
    final updated = SrsEngine.review(_round[_index], isKnown: isKnown);
    isKnown ? known++ : unknown++;
    _words = [for (final w in _words) w.id == updated.id ? updated : w];
    _index++;
    if (_index == _round.length) _nextRound();
    return updated;
  }

  void _nextRound() {
    _round = SrsEngine.dueWords(_words);
    _index = 0;
  }
}
