import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/core/widgets/bpm_odometer_text.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildHarness({
    required int value,
    bool disableAnimations = false,
    String? trailingText,
    String? finderText,
    bool includeFinderText = true,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Center(
            child: BpmOdometerText(
              key: const Key('odometer_root'),
              value: value,
              valueTextKey: const Key('bpm_value_text'),
              finderText: finderText,
              includeFinderText: includeFinderText,
              trailingText: trailingText,
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('BpmOdometerText', () {
    testWidgets(
      'maintains exact invariant width across digit changes within same digit count',
      (tester) async {
        await tester.pumpWidget(buildHarness(value: 111));
        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pumpAndSettle();

        final width111 = tester
            .getSize(find.byKey(const Key('odometer_root')))
            .width;

        for (final bpm in [144, 188, 279, 120]) {
          await tester.pumpWidget(buildHarness(value: bpm));
          await tester.pumpAndSettle();
          final width = tester
              .getSize(find.byKey(const Key('odometer_root')))
              .width;
          check(width).equals(width111);
        }

        // Also verify 2-digit invariant width (e.g. 31 vs 44 vs 89)
        await tester.pumpWidget(buildHarness(value: 31));
        await tester.pumpAndSettle();
        final width31 = tester
            .getSize(find.byKey(const Key('odometer_root')))
            .width;

        for (final bpm in [44, 79, 88]) {
          await tester.pumpWidget(buildHarness(value: bpm));
          await tester.pumpAndSettle();
          final width = tester
              .getSize(find.byKey(const Key('odometer_root')))
              .width;
          check(width).equals(width31);
        }
      },
    );

    testWidgets(
      'animates only changed digits upward on increment and downward on decrement',
      (tester) async {
        await tester.pumpWidget(buildHarness(value: 120));
        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pumpAndSettle();

        // Increment 120 -> 121: ones digit rolls upward (new '1' enters from +dy)
        await tester.pumpWidget(buildHarness(value: 121));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));

        final onesSlot = find.byKey(const ValueKey<String>('bpm_digit_ones'));
        final oldTransform = tester.widget<Transform>(
          find.descendant(of: onesSlot, matching: find.byType(Transform)).first,
        );
        final newTransform = tester.widget<Transform>(
          find.descendant(of: onesSlot, matching: find.byType(Transform)).last,
        );
        // Old digit exits upward (negative y), new digit enters from bottom (positive y)
        check(oldTransform.transform.getTranslation().y).isLessThan(0.0);
        check(newTransform.transform.getTranslation().y).isGreaterThan(0.0);

        // Hundreds and tens slots did not change, so they have no Transform
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('bpm_digit_hundreds')),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('bpm_digit_tens')),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );

        await tester.pumpAndSettle();

        // Decrement 121 -> 120: ones digit rolls downward (new '0' enters from -dy)
        await tester.pumpWidget(buildHarness(value: 120));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));

        final decOldTransform = tester.widget<Transform>(
          find.descendant(of: onesSlot, matching: find.byType(Transform)).first,
        );
        final decNewTransform = tester.widget<Transform>(
          find.descendant(of: onesSlot, matching: find.byType(Transform)).last,
        );
        check(decOldTransform.transform.getTranslation().y).isGreaterThan(0.0);
        check(decNewTransform.transform.getTranslation().y).isLessThan(0.0);

        await tester.pumpAndSettle();
      },
    );

    testWidgets('handles 99 <-> 100 transitions smoothly', (tester) async {
      await tester.pumpWidget(buildHarness(value: 99));
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('bpm_digit_hundreds')),
        findsNothing,
      );
      final width99 = tester
          .getSize(find.byKey(const Key('odometer_root')))
          .width;

      await tester.pumpWidget(buildHarness(value: 100));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('bpm_digit_hundreds')),
        findsOneWidget,
      );
      final width100 = tester
          .getSize(find.byKey(const Key('odometer_root')))
          .width;
      check(width100).isGreaterThan(width99);

      await tester.pumpWidget(buildHarness(value: 99));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('bpm_digit_hundreds')),
        findsNothing,
      );
      check(tester.getSize(find.byKey(const Key('odometer_root'))).width)
          .equals(width99);
    });

    testWidgets(
      'snaps immediately during rapid continuous slider bursts and respects disableAnimations',
      (tester) async {
        await tester.pumpWidget(buildHarness(value: 100));
        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pumpAndSettle();

        // Simulate rapid 16ms drag frames (3+ consecutive fast updates)
        await tester.pumpWidget(buildHarness(value: 105));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pumpWidget(buildHarness(value: 112));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pumpWidget(buildHarness(value: 124));
        await tester.pump(const Duration(milliseconds: 16));

        // During rapid burst, digit snaps with zero rolling Transform stack
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('bpm_digit_ones')),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );

        // Also check disableAnimations = true
        await tester.pumpWidget(
          buildHarness(value: 130, disableAnimations: true),
        );
        await tester.pump();
        await tester.pumpWidget(
          buildHarness(value: 135, disableAnimations: true),
        );
        await tester.pump(const Duration(milliseconds: 20));
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('bpm_digit_ones')),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'exposes finder text and trailing text cleanly and omits finder when disabled',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            value: 120,
            trailingText: ' BPM',
            finderText: '120 BPM',
            includeFinderText: true,
          ),
        );
        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('bpm_value_text')), findsOneWidget);
        expect(find.text('120 BPM'), findsOneWidget);

        await tester.pumpWidget(
          buildHarness(value: 120, includeFinderText: false),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('bpm_value_text')), findsNothing);
        expect(find.text('120'), findsNothing);
      },
    );
  });
}
