import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/domain/models/tempo_marking.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/core/widgets/tempo_marking_pill.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildHarness({
    required TempoMarking tempoMarking,
    bool includeTextKey = true,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Center(
          child: TempoMarkingPill(
            tempoMarking: tempoMarking,
            includeTextKey: includeTextKey,
          ),
        ),
      ),
    );
  }

  group('TempoMarkingPill', () {
    testWidgets('renders current marking label and animates transitions', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(tempoMarking: TempoMarking.moderato),
      );
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tempo_marking_text')), findsOneWidget);
      expect(find.text('Moderato'), findsOneWidget);

      await tester.pumpWidget(buildHarness(tempoMarking: TempoMarking.allegro));
      await tester.pumpAndSettle();

      expect(find.text('Allegro'), findsOneWidget);
      expect(find.text('Moderato'), findsNothing);
    });

    testWidgets('omits test key when includeTextKey is false', (tester) async {
      await tester.pumpWidget(
        buildHarness(tempoMarking: TempoMarking.vivace, includeTextKey: false),
      );
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tempo_marking_text')), findsNothing);
      expect(find.text('Vivace'), findsOneWidget);
    });
  });
}
