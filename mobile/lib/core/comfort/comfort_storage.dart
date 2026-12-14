import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'comfort_state.dart';

abstract class ComfortStorage {
  Future<ComfortState> read();
  Future<void> write(ComfortState state);
}

class PrefsComfortStorage implements ComfortStorage {
  const PrefsComfortStorage();

  static const String _largerTextKey = 'comfort_larger_text';
  static const String _highContrastKey = 'comfort_high_contrast';
  static const String _readAloudKey = 'comfort_read_aloud';
  static const String _reduceMotionKey = 'comfort_reduce_motion';
  static const String _darkModeKey = 'comfort_dark_mode';
  static const String _languageKey = 'comfort_language';

  @override
  Future<ComfortState> read() async {
    final prefs = await SharedPreferences.getInstance();
    return ComfortState(
      largerText: prefs.getBool(_largerTextKey) ?? false,
      highContrast: prefs.getBool(_highContrastKey) ?? false,
      readAloud: prefs.getBool(_readAloudKey) ?? false,
      reduceMotion: prefs.getBool(_reduceMotionKey) ?? false,
      darkMode: prefs.getBool(_darkModeKey) ?? false,
      language: AppLanguage.fromStorage(prefs.getString(_languageKey)),
    );
  }

  @override
  Future<void> write(ComfortState state) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setBool(_largerTextKey, state.largerText),
      prefs.setBool(_highContrastKey, state.highContrast),
      prefs.setBool(_readAloudKey, state.readAloud),
      prefs.setBool(_reduceMotionKey, state.reduceMotion),
      prefs.setBool(_darkModeKey, state.darkMode),
      prefs.setString(_languageKey, state.language.storageValue),
    ]);
  }
}

class InMemoryComfortStorage implements ComfortStorage {
  InMemoryComfortStorage([this._state = const ComfortState()]);

  ComfortState _state;

  @override
  Future<ComfortState> read() async => _state;

  @override
  Future<void> write(ComfortState state) async {
    _state = state;
  }
}
