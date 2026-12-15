import 'package:autocare_mobile/core/widgets/app_illustration.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every illustration is bundled as an SVG', () async {
    for (final illustration in AppIllustration.values) {
      final svg = await rootBundle.loadString(illustration.asset);
      expect(svg, startsWith('<svg'), reason: illustration.asset);
      // The Figma export's screen background must stay stripped out, or
      // the illustration shows as a grey box (and in dark mode).
      expect(
        svg,
        isNot(contains('fill="#F2F5F4"')),
        reason: illustration.asset,
      );
    }
  });
}
