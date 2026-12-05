import 'package:autocare_mobile/features/mechanics/domain/neighbourhood_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const known = ['Osu', 'Labone', 'Madina', 'East Legon', 'Adenta'];

  test(
    'matches whatever the case and spacing, returning the supported spelling',
    () {
      expect(matchNeighbourhood('  osu ', known), 'Osu');
      expect(matchNeighbourhood('EAST LEGON', known), 'East Legon');
      expect(matchNeighbourhood('Nkawkaw', known), isNull);
    },
  );

  test(
    'suggests names containing the first three letters, like the server',
    () {
      expect(suggestNeighbourhoods('Labbone', known), ['Labone']);
      expect(suggestNeighbourhoods('legonn', known), ['East Legon']);
    },
  );

  test('suggests every name when nothing is close', () {
    expect(suggestNeighbourhoods('Nkawkaw', known), known);
  });
}
