// Name rules for mechanic results, kept free of Flutter so they are easy to
// unit test (test/features/mechanics/domain/mechanic_display_test.dart).
// Translated lines live in presentation/utils/mechanic_text.dart.

const _demoPrefix = 'DEMO - ';

/// Demo names come as "DEMO - Kojo Auto Works". The DEMO tag shows the label,
/// so the name drops the prefix.
String displayName(String name) =>
    name.startsWith(_demoPrefix) ? name.substring(_demoPrefix.length) : name;

/// "Kojo Auto Works" → "KA". "Labone Brake & Tyre" → "LB".
String initials(String name) {
  final words = displayName(name)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && RegExp(r'[A-Za-z0-9]').hasMatch(w[0]))
      .toList();
  if (words.isEmpty) return '?';
  final letters = words.take(2).map((w) => w[0].toUpperCase()).join();
  return letters;
}
