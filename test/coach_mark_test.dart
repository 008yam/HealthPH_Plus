import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthphplus/widgets/coach_mark.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('coach marks navigate, persist completion, and reset', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final missingKey = GlobalKey();
    final firstKey = GlobalKey();
    final secondKey = GlobalKey();
    late BuildContext hostContext;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            hostContext = context;
            return Scaffold(
              body: Column(
                children: [
                  SizedBox(key: firstKey, width: 120, height: 60),
                  SizedBox(key: secondKey, width: 120, height: 60),
                ],
              ),
            );
          },
        ),
      ),
    );

    final steps = [
      CoachMarkStep(
        targetKey: missingKey,
        title: 'Missing',
        description: 'This target is not mounted.',
        icon: Icons.hide_source,
        color: Colors.grey,
      ),
      CoachMarkStep(
        targetKey: firstKey,
        title: 'First feature',
        description: 'The first mounted feature.',
        icon: Icons.looks_one_outlined,
        color: Colors.blue,
      ),
      CoachMarkStep(
        targetKey: secondKey,
        title: 'Second feature',
        description: 'The second mounted feature.',
        icon: Icons.looks_two_outlined,
        color: Colors.green,
      ),
    ];

    await CoachMark.showOnce(
      hostContext,
      discoveryKey: 'test_tour',
      steps: steps,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('coach-mark-overlay')), findsOneWidget);
    expect(find.text('Missing'), findsNothing);
    expect(find.text('First feature'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Second feature'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('First feature'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('coach-mark-overlay')), findsNothing);

    await CoachMark.showOnce(
      hostContext,
      discoveryKey: 'test_tour',
      steps: steps,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('coach-mark-overlay')), findsNothing);

    await CoachMark.resetAllDiscoveries();
    await CoachMark.showOnce(
      hostContext,
      discoveryKey: 'test_tour',
      steps: steps,
    );
    await tester.pumpAndSettle();
    expect(find.text('First feature'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
  });

  testWidgets('coach card fits a landscape phone with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(568, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final targetKey = GlobalKey();
    late BuildContext hostContext;

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) {
            hostContext = context;
            return Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(key: targetKey, width: 180, height: 48),
              ),
            );
          },
        ),
      ),
    );

    final showCoachMark = CoachMark.show(
      hostContext,
      steps: [
        CoachMarkStep(
          targetKey: targetKey,
          title: 'A helpful feature with a longer title',
          description:
              'This longer description verifies that translated guidance remains readable without overflowing on a short landscape screen.',
          icon: Icons.info_outline,
          color: Colors.blue,
        ),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    await showCoachMark;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('coach-mark-overlay')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tapAt(const Offset(8, 312));
    await tester.pump();
    expect(find.byKey(const ValueKey('coach-mark-overlay')), findsNothing);
  });
}
