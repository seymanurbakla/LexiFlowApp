import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'quiz_session.dart';
import 'test_sentence.dart';

/// Keeps the one unfinished test, so it can be continued after leaving it or closing the app.
class OpenTest extends ChangeNotifier {
  OpenTest(this._prefs);

  static const key = 'lexiflow_open_test';
  static const keys = {key};

  final SharedPreferences _prefs;

  void save(QuizSession session) {
    _prefs.setString(key, jsonEncode(session.toJson()));
    notifyListeners();
  }

  void clear() {
    _prefs.remove(key);
    notifyListeners();
  }

  /// The saved test with the current [words], or null if there is none that can be continued.
  QuizSession? restore(List<Word> words, [TestSentences sentences = const TestSentences()]) {
    final saved = _prefs.getString(key);
    if (saved == null) return null;
    try {
      return QuizSession.fromJson(jsonDecode(saved) as Map<String, dynamic>, words, sentences);
    } catch (_) {
      // Only a practice test is lost, so unreadable data is treated as no test.
      return null;
    }
  }
}
