import 'package:flutter/widgets.dart';

/// The language the user picked in comfort settings.
/// [system] follows the phone, falling back to English.
enum AppLanguage {
  system('system', null),
  english('en', Locale('en')),
  french('fr', Locale('fr'));

  const AppLanguage(this.storageValue, this.locale);

  final String storageValue;

  /// `null` means "use the phone's language".
  final Locale? locale;

  static AppLanguage fromStorage(String? value) => AppLanguage.values
      .firstWhere((l) => l.storageValue == value, orElse: () => system);
}
