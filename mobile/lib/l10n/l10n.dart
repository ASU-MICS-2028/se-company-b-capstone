import 'package:flutter/widgets.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

/// Locales the app ships translations for. English is the fallback.
const List<Locale> kSupportedLocales = [Locale('en'), Locale('fr')];

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
