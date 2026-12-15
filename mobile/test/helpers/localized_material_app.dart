import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// A [MaterialApp] with the app's translations wired in, for widget tests
/// that pump a screen without the full `AutoCareApp`.
Widget localizedMaterialApp({
  required Widget home,
  Locale locale = const Locale('en'),
  ThemeData? theme,
  ThemeData? darkTheme,
  ThemeMode? themeMode,
}) {
  return MaterialApp(
    locale: locale,
    theme: theme,
    darkTheme: darkTheme,
    themeMode: themeMode,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: kSupportedLocales,
    home: home,
  );
}
