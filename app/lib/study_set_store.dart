import 'package:flutter/foundation.dart';

import 'models.dart';
import 'sample_sets.dart';
import 'srs_engine.dart';
import 'storage.dart';

class StudySetStore extends ChangeNotifier {
  StudySetStore(this._storage) {
    _load();
  }

  final SetStorage _storage;
  List<StudySet> _sets = [];
  bool _isUnreadable = false;
  bool _saveFailed = false;

  List<StudySet> get sets => List.unmodifiable(_sets);

  /// True while the saved file exists but could not be read. Nothing is written in this state.
  bool get isUnreadable => _isUnreadable;

  /// True when the last change is only in memory, for example because the device is full.
  bool get saveFailed => _saveFailed;

  List<Word> get allWords => [for (final set in _sets) ...set.cards];

  /// Words for "Today's review": studied at least once and due again.
  /// Words the user has never studied start from their own set instead.
  List<Word> get reviewWords => SrsEngine.dueWords(allWords).where((w) => w.isStudied).toList();

  List<Word> get hardWords => allWords.where((w) => w.isHard).toList()
    ..sort((a, b) {
      final byWrong = b.wrongCount.compareTo(a.wrongCount);
      return byWrong != 0 ? byWrong : a.word.toLowerCase().compareTo(b.word.toLowerCase());
    });

  StudySet? setById(String id) => _sets.where((s) => s.id == id).firstOrNull;

  /// Adds a new set, or replaces the one with the same id.
  void saveSet(StudySet set) {
    final index = _sets.indexWhere((s) => s.id == set.id);
    _change(index < 0 ? [..._sets, set] : ([..._sets]..[index] = set));
  }

  void deleteSet(String id) => _change([
    for (final s in _sets)
      if (s.id != id) s,
  ]);

  void updateWord(Word word) {
    for (final set in _sets) {
      final index = set.cards.indexWhere((c) => c.id == word.id);
      if (index >= 0) {
        return saveSet(set.copyWith(cards: [...set.cards]..[index] = word));
      }
    }
  }

  static String _key(String word) => word.trim().toLowerCase();

  /// The words that are not in any of the user's sets yet, however they are capitalized there.
  List<Word> missing(List<Word> words) {
    final owned = {for (final w in allWords) _key(w.word)};
    return words.where((w) => !owned.contains(_key(w.word))).toList();
  }

  /// Copies ready-made words into the set with this id, or into the one with this title, which is created
  /// if needed. Words the user already has are skipped. Returns how many were added.
  int addWords(List<Word> words, {String? setId, required String title}) {
    final added = [for (final w in missing(words)) w.asNew()];
    if (added.isEmpty || _isUnreadable) return 0;
    final target =
        (setId == null ? _sets.where((s) => s.title == title).firstOrNull : setById(setId)) ??
        StudySet(title: title);
    saveSet(target.copyWith(cards: [...target.cards, ...added]));
    return added.length;
  }

  /// Adds the sample sets next to the user's own. Samples already in the list are skipped.
  void addSamples() {
    final titles = {for (final s in _sets) s.title};
    _change([
      ..._sets,
      for (final s in makeSampleSets())
        if (!titles.contains(s.title)) s,
    ]);
  }

  String exportJson() => SetStorage.encode(_sets);

  /// Adds the sets of a backup. A set with the same id is replaced. Throws if the text is not a backup.
  void importJson(String text) {
    final merged = {for (final s in _sets) s.id: s};
    for (final set in SetStorage.decode(text)) {
      merged[set.id] = set;
    }
    _change(merged.values.toList());
  }

  void retryLoading() {
    if (!_isUnreadable) return;
    _load();
    notifyListeners();
  }

  /// The day may have changed while the app was in the background.
  void refresh() => notifyListeners();

  /// Keeps the unreadable file under another name and starts again with the samples.
  /// Returns false, changing nothing, if the old file could not be kept.
  bool startFreshKeepingBackup() {
    if (!_isUnreadable) return false;
    try {
      _storage.setAside();
    } catch (_) {
      return false;
    }
    _load();
    notifyListeners();
    return true;
  }

  void _load() {
    final result = _storage.load();
    _isUnreadable = result is Unreadable;
    switch (result) {
      case Loaded(:final sets):
        _sets = sets;
      case Missing():
        // Only a real first launch gets the samples. An empty saved list means the user deleted them.
        _sets = makeSampleSets();
        _save();
      case Unreadable():
        _sets = [];
    }
  }

  void _change(List<StudySet> sets) {
    if (_isUnreadable) return;
    _sets = sets;
    _save();
    notifyListeners();
  }

  void _save() {
    try {
      _storage.save(_sets);
      _saveFailed = false;
    } catch (_) {
      _saveFailed = true;
    }
  }
}
