import 'package:autocare_mobile/features/mechanics/domain/mechanic_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('displayName drops the DEMO prefix (the tag shows it)', () {
    expect(displayName('DEMO - Kojo Auto Works'), 'Kojo Auto Works');
    expect(displayName('Adabraka Brake Clinic'), 'Adabraka Brake Clinic');
  });

  test('initials use the first two words and skip symbols', () {
    expect(initials('DEMO - Kojo Auto Works'), 'KA');
    expect(initials('Labone Brake & Tyre'), 'LB');
    expect(initials('Kwame'), 'K');
  });
}
