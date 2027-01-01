import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'settings.dart';

/// Reads English text aloud with the phone's own voice and the accent chosen in the settings.
/// The native side is in `AppDelegate.swift` (iOS) and `MainActivity.kt` (Android).
class Speech {
  Speech(this._settings);

  static const _channel = MethodChannel('lexiflow/speech');

  final AppSettings _settings;

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    await _call('speak', {'text': text.trim(), 'accent': _settings.accent.code});
  }

  Future<void> stop() => _call('stop');

  Future<void> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (error) {
      debugPrint('Speech failed: $error');
    } on MissingPluginException {
      debugPrint('Speech is not available here.');
    }
  }
}
