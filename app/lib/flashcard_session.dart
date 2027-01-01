import 'models.dart';
import 'srs_engine.dart';

/// Shows the given words in rounds, due or not. Missed words come back in the next round until they are known.
class FlashcardSession {
  FlashcardSession(List<Word> words) : _round = [...words];

  List<Word> _round;
  List<Word> _missed = [];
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
    if (isKnown) {
      known++;
    } else {
      unknown++;
      _missed.add(updated);
    }
    _index++;
    if (_index == _round.length) {
      _round = _missed;
      _missed = [];
      _index = 0;
    }
    return updated;
  }
}
