import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// NFR-04: tap targets at least 44 × 44, the size in the requirements
/// (docs/requirements/ux-and-requirements.md) and the Figma designs. Android's
/// own guideline, `androidTapTargetGuideline`, asks for 48 dp; see #167.
const AccessibilityGuideline nfr04TapTargetGuideline =
    MinimumTapTargetGuideline(
      size: Size(44, 44),
      link: 'docs/requirements/ux-and-requirements.md (NFR-04)',
    );

/// NFR-04 (#167): checks the screen currently shown against:
///
/// - [nfr04TapTargetGuideline]: tap targets at least 44 × 44.
/// - `labeledTapTargetGuideline`: every tappable control has a label that a
///   screen reader can say.
/// - `textContrastGuideline`: text contrast at least 4.5:1 (3:1 for large
///   text), as in WCAG 2.1 AA.
///
/// Call it after the screen has settled. Every guideline is checked, and a
/// failure lists all the problems found, not only the first. Semantics are
/// switched on for the check and off again afterwards.
///
/// `--dart-define=A11Y_SURVEY=true` prints the problems instead of failing,
/// to list everything at once.
Future<void> expectAccessible(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    final problems = <String>[];
    for (final guideline in <AccessibilityGuideline>[
      nfr04TapTargetGuideline,
      labeledTapTargetGuideline,
      textContrastGuideline,
    ]) {
      final result = await guideline.evaluate(tester);
      if (!result.passed) {
        problems.add('${guideline.description}:\n${result.reason}');
      }
    }
    if (problems.isEmpty) return;
    if (const bool.fromEnvironment('A11Y_SURVEY')) {
      // ignore: avoid_print
      print(
        'A11Y_SURVEY ${tester.testDescription}\n${problems.join('\n')}\nEND_A11Y',
      );
      return;
    }
    fail('Accessibility problems (NFR-04):\n\n${problems.join('\n\n')}');
  } finally {
    handle.dispose();
  }
}
