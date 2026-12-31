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

/// App language and speech accent. The keys match the first iOS version, so an update keeps them.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    final code = _prefs.getString(languageKey);
    _language = AppLanguage.values.firstWhere((l) => l.code == code, orElse: () => AppLanguage.turkish);
    final accentCode = _prefs.getString(accentKey);
    _accent = SpeechAccent.values.firstWhere((a) => a.code == accentCode, orElse: () => SpeechAccent.us);
    _currentLanguage = _language;
  }

  static const languageKey = 'lexiflow_app_language';
  static const accentKey = 'lexiflow_selected_speech_accent';

  final SharedPreferences _prefs;
  late AppLanguage _language;
  late SpeechAccent _accent;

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
}

AppLanguage _currentLanguage = AppLanguage.turkish;

/// Picks the text for the current app language.
// ignore: non_constant_identifier_names
String L(String tr, String en) => _currentLanguage == AppLanguage.turkish ? tr : en;
