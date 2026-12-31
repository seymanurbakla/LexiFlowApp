import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  turkish('tr', 'Türkçe'),
  english('en', 'English');

  const AppLanguage(this.code, this.displayName);
  final String code;
  final String displayName;
}

enum SpeechAccent {
  us('en-US'),
  gb('en-GB');

  const SpeechAccent(this.code);
  final String code;

  String get displayName => switch (this) {
    us => L('Amerikan (en-US)', 'American (en-US)'),
    gb => L('İngiliz (en-GB)', 'British (en-GB)'),
  };
}

/// App language, speech accent and the daily number of new words. The first two keys match the first iOS version, so an update keeps them.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    final code = _prefs.getString(languageKey);
    _language = AppLanguage.values.firstWhere((l) => l.code == code, orElse: () => AppLanguage.turkish);
    final accentCode = _prefs.getString(accentKey);
    _accent = SpeechAccent.values.firstWhere((a) => a.code == accentCode, orElse: () => SpeechAccent.us);
    final newWords = _prefs.getInt(dailyNewWordsKey);
    _dailyNewWords = newWordChoices.contains(newWords) ? newWords! : newWordChoices.first;
    _currentLanguage = _language;
  }

  static const languageKey = 'lexiflow_app_language';
  static const accentKey = 'lexiflow_selected_speech_accent';

  static const dailyNewWordsKey = 'lexiflow_daily_new_words';

  static const keys = {languageKey, accentKey, dailyNewWordsKey};

  static const newWordChoices = [5, 10, 20];

  final SharedPreferences _prefs;
  late AppLanguage _language;
  late SpeechAccent _accent;
  late int _dailyNewWords;

  AppLanguage get language => _language;
  set language(AppLanguage value) {
    _language = value;
    _currentLanguage = value;
    _prefs.setString(languageKey, value.code);
    notifyListeners();
  }

  SpeechAccent get accent => _accent;
  set accent(SpeechAccent value) {
    _accent = value;
    _prefs.setString(accentKey, value.code);
    notifyListeners();
  }

  /// How many never studied words the cards may bring each day, over all sets.
  int get dailyNewWords => _dailyNewWords;
  set dailyNewWords(int value) {
    _dailyNewWords = value;
    _prefs.setInt(dailyNewWordsKey, value);
    notifyListeners();
  }
}

AppLanguage _currentLanguage = AppLanguage.turkish;

/// Picks the text for the current app language.
// ignore: non_constant_identifier_names
String L(String tr, String en) => _currentLanguage == AppLanguage.turkish ? tr : en;
