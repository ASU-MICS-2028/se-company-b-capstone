import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autocare_mobile/features/auth/presentation/widgets/slide_to_start.dart';

void main() {
  late int started;

  Widget host({bool reduceMotion = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: SlideToStart(
              label: 'Get started',
              onCompleted: () => started++,
            ),
          ),
        ),
      ),
    ),
  );

  final knob = find.byKey(const Key('slide_to_start_knob'));
  final pill = find.byKey(const Key('slide_to_start'));

  setUp(() => started = 0);

  testWidgets('a tap still starts, so sliding is never required', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(started, 1);
  });

  testWidgets('sliding the car to the end starts', (tester) async {
    await tester.pumpWidget(host());
    final width = tester.getSize(pill).width;
    await tester.drag(knob, Offset(width, 0));
    await tester.pumpAndSettle();
    expect(started, 1);
    // The car goes home again for when the driver comes back.
    expect(tester.getTopLeft(knob).dx, lessThan(tester.getCenter(pill).dx));
  });

  testWidgets('a short slide springs back without starting', (tester) async {
    await tester.pumpWidget(host());
    final home = tester.getTopLeft(knob);
    await tester.timedDrag(
      knob,
      const Offset(60, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(started, 0);
    expect(tester.getTopLeft(knob), home);
  });

  testWidgets('works with Reduce motion on', (tester) async {
    await tester.pumpWidget(host(reduceMotion: true));
    final width = tester.getSize(pill).width;
    await tester.drag(knob, Offset(width, 0));
    await tester.pump();
    expect(started, 1);
  });

  testWidgets('screen readers get one button they can activate', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host());

    expect(
      tester.getSemantics(find.bySemanticsLabel('Get started')),
      isSemantics(
        isButton: true,
        hint: 'Slide or tap to start',
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('›››'), findsNothing);

    tester.semantics.tap(find.semantics.byLabel('Get started'));
    await tester.pumpAndSettle();
    expect(started, 1);
    handle.dispose();
  });

  testWidgets('meets the Android tap-target and label guidelines (NFR-04)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host());
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
