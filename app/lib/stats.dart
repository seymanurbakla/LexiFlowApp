import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Test answers for the words of one type.
class TypeAccuracy {
  const TypeAccuracy(this.category, this.right, this.total);

  /// Fewer answers than this say too little for a percentage.
  static const minimum = 10;

  final WordCategory category;
  final int right;
  final int total;

  bool get isReliable => total >= minimum;
  double get fraction => right / total;
}

/// Day streak, today's right answers, today's new words and the test answers by word type. The first four keys match the first iOS version,
/// so an update keeps them.
class StudyStats extends ChangeNotifier {
  StudyStats(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const keys = {
    'currentStreak',
    'lastStudyDateString',
    'wordsLearnedToday',
    'lastWordLearnedDateString',
    'newWordsToday',
    'newWordsAllowedToday',
    'lastNewWordsDateString',
    _answersByTypeKey,
  };

  static const _answersByTypeKey = 'testAnswersByType';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  String _day(int offset) {
    final now = _clock();
    return DateTime(now.year, now.month, now.day + offset).toIso8601String().substring(0, 10);
  }

  String? get _lastStudyDay => _prefs.getString('lastStudyDateString');

  /// 0 once a whole day has been missed.
  int get streak =>
      _lastStudyDay == _day(0) || _lastStudyDay == _day(-1) ? _prefs.getInt('currentStreak') ?? 0 : 0;

  int get correctToday =>
      _prefs.getString('lastWordLearnedDateString') == _day(0) ? _prefs.getInt('wordsLearnedToday') ?? 0 : 0;

  void logCorrectAnswer() {
    final correct = correctToday + 1;
    if (_lastStudyDay != _day(0)) {
      _prefs.setInt('currentStreak', streak + 1);
      _prefs.setString('lastStudyDateString', _day(0));
    }
    _prefs.setInt('wordsLearnedToday', correct);
    _prefs.setString('lastWordLearnedDateString', _day(0));
    notifyListeners();
  }

  /// Right answers and all answers by type. Unreadable data counts as no answers.
  Map<String, (int, int)> get _answersByType {
    try {
      final saved = jsonDecode(_prefs.getString(_answersByTypeKey) ?? '{}') as Map<String, dynamic>;
      return saved.map((type, counts) => MapEntry(type, ((counts as List)[0] as int, counts[1] as int)));
    } catch (_) {
      return {};
    }
  }

  void logTestAnswer(WordCategory category, {required bool isCorrect}) {
    final answers = _answersByType;
    final (right, total) = answers[category.name] ?? (0, 0);
    answers[category.name] = (right + (isCorrect ? 1 : 0), total + 1);
    _prefs.setString(
      _answersByTypeKey,
      jsonEncode(answers.map((type, counts) => MapEntry(type, [counts.$1, counts.$2]))),
    );
    notifyListeners();
  }

  /// The types asked in tests so far: the hardest first, then those with too few answers for a percentage.
  List<TypeAccuracy> get accuracyByType {
    final answers = _answersByType;
    final types = [
      for (final category in WordCategory.values)
        if (answers[category.name] case (final right, final total) when total > 0)
          TypeAccuracy(category, right, total),
    ];
    return [
      ...types.where((t) => t.isReliable).toList()..sort((a, b) => a.fraction.compareTo(b.fraction)),
      ...types.where((t) => !t.isReliable).toList()..sort((a, b) => b.total.compareTo(a.total)),
    ];
  }

  int _newWordsValue(String key) =>
      _prefs.getString('lastNewWordsDateString') == _day(0) ? _prefs.getInt(key) ?? 0 : 0;

  /// Words studied on a card for the first time today, over all sets.
  int get newWordsToday => _newWordsValue('newWordsToday');

  /// Total raised by "5 more words", 0 if it was not used today.
  int get _allowedToday => _newWordsValue('newWordsAllowedToday');

  /// How many more new words the cards may bring today.
  int newWordsLeft(int dailyLimit) => max(max(dailyLimit, _allowedToday) - newWordsToday, 0);

  void logNewWord() => _saveNewWords(newWordsToday + 1, _allowedToday);

  /// Makes room for at least [count] more new words, for today only.
  void allowMoreNewWords(int count) =>
      _saveNewWords(newWordsToday, max(_allowedToday, newWordsToday + count));

  void _saveNewWords(int studied, int allowed) {
    _prefs.setInt('newWordsToday', studied);
    _prefs.setInt('newWordsAllowedToday', allowed);
    _prefs.setString('lastNewWordsDateString', _day(0));
    notifyListeners();
  }
}
