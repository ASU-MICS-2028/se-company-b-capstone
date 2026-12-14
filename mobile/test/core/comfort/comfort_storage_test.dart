import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const storage = PrefsComfortStorage();

  test('language round-trips through shared preferences', () async {
    SharedPreferences.setMockInitialValues({});
    await storage.write(const ComfortState(language: AppLanguage.french));
    expect((await storage.read()).language, AppLanguage.french);
  });

  test(
    'language defaults to the phone setting when nothing is stored',
    () async {
      SharedPreferences.setMockInitialValues({});
      expect((await storage.read()).language, AppLanguage.system);
    },
  );

  test(
    'an unrecognised stored language falls back to the phone setting',
    () async {
      SharedPreferences.setMockInitialValues({'comfort_language': 'xx'});
      expect((await storage.read()).language, AppLanguage.system);
    },
  );
}
