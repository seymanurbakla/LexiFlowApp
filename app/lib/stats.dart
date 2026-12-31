import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Day streak and today's right answers. The keys match the first iOS version, so an update keeps them.
class StudyStats extends ChangeNotifier {
  StudyStats(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const keys = {
    'currentStreak',
    'lastStudyDateString',
    'wordsLearnedToday',
    'lastWordLearnedDateString',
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
}
