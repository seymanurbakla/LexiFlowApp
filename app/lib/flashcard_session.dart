import 'models.dart';
import 'srs_engine.dart';

/// Shows the given words in rounds, due or not. Missed words come back in the next round until they are known.
/// The order is random, with words that were studied before always ahead of new ones.
class FlashcardSession {
  FlashcardSession(List<Word> words) : _round = _mix(words);

  List<Word> _round;
  List<Word> _missed = [];
  int _index = 0;
  int known = 0;
  int unknown = 0;

  bool get isFinished => _round.isEmpty;
  Word? get current => isFinished ? null : _round[_index];
  int get position => _index + 1;
  int get roundLength => _round.length;

  /// Cards still to come in this round, with the one on screen.
  int get remaining => _round.length - _index;

  /// Mixes the cards that are left in this round, with the one on screen.
  void shuffle() {
    if (remaining < 2) return;
    final shown = current!.id;
    _round = [..._round.take(_index), ..._mix(_round.skip(_index), notFirst: shown)];
  }

  /// [notFirst] only opens the list when nothing else can.
  static List<Word> _mix(Iterable<Word> words, {String? notFirst}) {
    List<Word> mixed(bool isStudied) {
      final part = words.where((w) => w.isStudied == isStudied).toList()..shuffle();
      if (part.length > 1 && part.first.id == notFirst) part.add(part.removeAt(0));
      return part;
    }

    return [...mixed(true), ...mixed(false)];
  }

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
      _round = _mix(_missed, notFirst: updated.id);
      _missed = [];
      _index = 0;
    }
    return updated;
  }
}
