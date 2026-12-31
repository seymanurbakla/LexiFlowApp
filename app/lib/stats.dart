import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Day streak, today's right answers and today's new words. The first four keys match the first iOS version,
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
  };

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
