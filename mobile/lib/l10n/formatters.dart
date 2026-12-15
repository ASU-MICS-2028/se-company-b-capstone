import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// `27 Nov 2026` / `27 nov. 2026`.
String formatDisplayDate(Locale locale, DateTime date) =>
    DateFormat('d MMM y', locale.toLanguageTag()).format(date);

/// `21 Nov` / `21 nov.`.
String formatShortDate(Locale locale, DateTime date) =>
    DateFormat('d MMM', locale.toLanguageTag()).format(date);

/// `23 Nov, 06:00` / `23 nov., 06:00`, in the phone's time zone.
String formatDayTime(Locale locale, DateTime date) =>
    DateFormat('d MMM, HH:mm', locale.toLanguageTag()).format(date.toLocal());
