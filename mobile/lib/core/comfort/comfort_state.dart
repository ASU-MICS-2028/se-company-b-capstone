import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'app_language.dart';

/// User-selected comfort and accessibility preferences (Figma A5 & G4).
class ComfortState extends Equatable {
  const ComfortState({
    this.largerText = false,
    this.highContrast = false,
    this.readAloud = false,
    this.reduceMotion = false,
    this.darkMode = false,
    this.language = AppLanguage.system,
  });

  final bool largerText;
  final bool highContrast;
  final bool readAloud;
  final bool reduceMotion;
  final bool darkMode;
  final AppLanguage language;

  ThemeMode get themeMode => darkMode ? ThemeMode.dark : ThemeMode.light;

  double get textScaleFactor => largerText ? 1.2 : 1.0;

  ComfortState copyWith({
    bool? largerText,
    bool? highContrast,
    bool? readAloud,
    bool? reduceMotion,
    bool? darkMode,
    AppLanguage? language,
  }) {
    return ComfortState(
      largerText: largerText ?? this.largerText,
      highContrast: highContrast ?? this.highContrast,
      readAloud: readAloud ?? this.readAloud,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      darkMode: darkMode ?? this.darkMode,
      language: language ?? this.language,
    );
  }

  @override
  List<Object?> get props => [
    largerText,
    highContrast,
    readAloud,
    reduceMotion,
    darkMode,
    language,
  ];
}
