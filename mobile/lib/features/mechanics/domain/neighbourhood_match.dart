// Neighbourhood matching, kept in step with the backend's
// `resolve_neighbourhood` (backend/app/modules/mechanics/matching.py)
// so the app and the server agree on what is "unknown" (F6).

String _normalise(String name) => name.trim().toLowerCase();

/// The supported spelling of [typed] ("osu " → "Osu"), or null if unknown.
String? matchNeighbourhood(String typed, List<String> known) {
  final wanted = _normalise(typed);
  for (final name in known) {
    if (_normalise(name) == wanted) return name;
  }
  return null;
}

/// Names that contain the first three letters typed; all names if none do.
List<String> suggestNeighbourhoods(String typed, List<String> known) {
  final wanted = _normalise(typed);
  if (wanted.isEmpty) return known;
  final prefix = wanted.length > 3 ? wanted.substring(0, 3) : wanted;
  final matches = known.where((n) => _normalise(n).contains(prefix)).toList();
  return matches.isEmpty ? known : matches;
}
