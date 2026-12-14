import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_language.dart';
import 'comfort_state.dart';
import 'comfort_storage.dart';

/// Persists and broadcasts accessibility and comfort settings (Figma A5 & G4).
class ComfortCubit extends Cubit<ComfortState> {
  ComfortCubit(this._storage) : super(const ComfortState());

  final ComfortStorage _storage;

  Future<void> load() async {
    final saved = await _storage.read();
    emit(saved);
  }

  Future<void> setLargerText(bool value) =>
      _update(state.copyWith(largerText: value));

  Future<void> setHighContrast(bool value) =>
      _update(state.copyWith(highContrast: value));

  Future<void> setReadAloud(bool value) =>
      _update(state.copyWith(readAloud: value));

  Future<void> setReduceMotion(bool value) =>
      _update(state.copyWith(reduceMotion: value));

  Future<void> setDarkMode(bool value) =>
      _update(state.copyWith(darkMode: value));

  Future<void> setLanguage(AppLanguage value) =>
      _update(state.copyWith(language: value));

  Future<void> _update(ComfortState next) async {
    emit(next);
    await _storage.write(next);
  }
}
