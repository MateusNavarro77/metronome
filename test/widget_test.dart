import 'package:checks/checks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:metronome/data/services/simulated_metronome_engine.dart';
import 'package:metronome/main.dart';
import 'package:metronome/ui/features/metronome/views/widgets/beat_indicator_bar.dart';
import 'package:metronome/ui/features/metronome/views/widgets/bpm_control_section.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'MetronomeApp renders initial 120 BPM in 4/4 and responds to controls',
    (WidgetTester tester) async {
      final simulatedEngine = SimulatedMetronomeEngine();

      await tester.pumpWidget(MetronomeApp(engineOverride: simulatedEngine));

      // Verify initial state (UI-01, UI-08): 120 BPM, Allegro, 4/4, STOPPED
      expect(find.byKey(const Key('bpm_value_text')), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('Allegro'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('play_stop_button')),
          matching: find.byIcon(Icons.play_arrow_rounded),
        ),
        findsOneWidget,
      );

      // Tap '+' button to increment BPM to 121 (FR-BPM-02)
      await tester.tap(find.byKey(const Key('bpm_increment_button')));
      await tester.pump();
      expect(find.text('121'), findsOneWidget);

      // Verify compact rhythm pill bar sits directly below BeatIndicatorBar and above BPM controls
      final beatBarRect = tester.getRect(find.byType(BeatIndicatorBar));
      final rhythmPillRect = tester.getRect(
        find.byKey(const Key('meter_and_subdivision_pill_bar')),
      );
      final bpmRect = tester.getRect(
        find.byKey(BpmControlSection.classicSectionKey),
      );
      check(rhythmPillRect.top >= beatBarRect.bottom).isTrue();
      check(rhythmPillRect.bottom <= bpmRect.top).isTrue();
      expect(find.text('♩ 1x'), findsOneWidget);

      // Verify Accent toggle is present and toggles between ON and OFF
      expect(find.byKey(const Key('accent_toggle_button')), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      await tester.tap(find.byKey(const Key('accent_toggle_button')));
      await tester.pump();
      expect(find.byIcon(Icons.volume_mute_rounded), findsOneWidget);
      await tester.tap(find.byKey(const Key('accent_toggle_button')));
      await tester.pump();
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

      // Tap '-' button twice to decrement BPM to 119 -> Moderato (FR-AND-02)
      await tester.tap(find.byKey(const Key('bpm_decrement_button')));
      await tester.tap(find.byKey(const Key('bpm_decrement_button')));
      await tester.pump();
      expect(find.text('119'), findsOneWidget);
      expect(find.text('Moderato'), findsOneWidget);

      // Select 6/8 time signature via the Time Signature bottom sheet (FR-CMP-01)
      expect(find.text('4/4'), findsOneWidget);
      await tester.tap(find.byKey(const Key('time_signature_selector_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('time_signature_bottom_sheet')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('time_sig_6/8')));
      await tester.pumpAndSettle();
      // Sheet auto-closes on preset tap and Beat indicator shows 6 beat capsules
      expect(
        find.byKey(const Key('time_signature_bottom_sheet')),
        findsNothing,
      );
      expect(find.text('6/8'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);

      // Test custom numerator & denominator inside Time Signature bottom sheet (FR-CMP-03)
      await tester.tap(find.byKey(const Key('time_signature_selector_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('custom_numerator_increment')));
      await tester.pump();
      // Sheet stays open while adjusting custom numerator/denominator (7/8)
      expect(
        find.byKey(const Key('time_signature_bottom_sheet')),
        findsOneWidget,
      );
      expect(find.text('7/8'), findsWidgets);
      await tester.tap(find.byKey(const Key('custom_denominator_4')));
      await tester.pump();
      expect(find.text('7/4'), findsWidgets);

      // Dismiss bottom sheet by tapping outside (barrier)
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('time_signature_bottom_sheet')),
        findsNothing,
      );
      expect(find.text('7/4'), findsOneWidget);

      // Select Triplets subdivision via Subdivision bottom sheet (FR-SUB-01, FR-SUB-04)
      await tester.tap(find.byKey(const Key('subdivision_selector_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('subdivision_bottom_sheet')), findsOneWidget);
      await tester.tap(find.byKey(const Key('subdivision_triplet')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('subdivision_bottom_sheet')), findsNothing);
      expect(find.text('♪♪♪ 3x'), findsOneWidget);

      // Tap Play/Stop button to start playback (FR-PLY-01..03)
      await tester.tap(find.byKey(const Key('play_stop_button')));
      await tester.pump();
      check(simulatedEngine.isPlaying).isTrue();

      // Tap Play/Stop button again to stop playback (FR-PLY-04)
      await tester.tap(find.byKey(const Key('play_stop_button')));
      await tester.pump();
      check(simulatedEngine.isPlaying).isFalse();

      // Open Preferences via navigation rail destination
      await tester.tap(find.byKey(const Key('rail_destination_settings')));
      await tester.pumpAndSettle();

      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);

      // Switch to Light theme
      await tester.tap(find.byKey(const Key('theme_mode_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light').last);
      await tester.pumpAndSettle();

      // Return to Metronome view via navigation rail
      await tester.tap(find.byKey(const Key('rail_destination_metronome')));
      await tester.pumpAndSettle();

      expect(find.text('Metronome'), findsWidgets);

      // Save current configuration (119 BPM, 7/4, Triplets) as a preset (UC-06)
      await tester.tap(find.byKey(const Key('save_preset_header_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('preset_name_input')),
        'Odd Meter Triplets',
      );
      await tester.ensureVisible(
        find.byKey(const Key('preset_editor_save_button')),
      );
      await tester.tap(find.byKey(const Key('preset_editor_save_button')));
      await tester.pumpAndSettle();

      // Verify saved preset appears in the Presets tab
      await tester.tap(find.byKey(const Key('rail_destination_presets')));
      await tester.pumpAndSettle();
      expect(find.text('Odd Meter Triplets'), findsOneWidget);

      // Switch language to Portuguese in Settings and verify localized UI
      await tester.tap(find.byKey(const Key('rail_destination_settings')));
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      final languageDropdown = find.byKey(const Key('language_dropdown'));
      await tester.ensureVisible(languageDropdown);
      await tester.tap(languageDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Português').last);
      await tester.pumpAndSettle();

      expect(find.text('Preferências'), findsOneWidget);
      expect(find.text('Aparência'), findsOneWidget);
      expect(find.text('Idioma'), findsOneWidget);
      expect(find.text('Sons e volumes'), findsOneWidget);

      // Navigate back to Metronome and verify Portuguese labels and tooltips
      await tester.tap(find.byKey(const Key('rail_destination_metronome')));
      await tester.pumpAndSettle();
      expect(find.text('Metrônomo'), findsWidgets);
      expect(find.text('Salvar Preset'), findsOneWidget);
      check(
        tester
            .widget<M3EButton>(
              find.byKey(const Key('time_signature_selector_button')),
            )
            .tooltip,
      ).equals('Compasso');
      check(
        tester
            .widget<M3EButton>(
              find.byKey(const Key('subdivision_selector_button')),
            )
            .tooltip,
      ).equals('Subdivisão');

      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pump();
    },
  );

  testWidgets(
    'Preferences toggle switches between classic horizontal and physical vertical BPM styles with left/right positioning',
    (WidgetTester tester) async {
      final simulatedEngine = SimulatedMetronomeEngine();

      await tester.pumpWidget(MetronomeApp(engineOverride: simulatedEngine));
      await tester.pumpAndSettle();

      // Default is classic horizontal style
      expect(find.byKey(BpmControlSection.classicSectionKey), findsOneWidget);
      expect(find.byKey(BpmControlSection.verticalSliderKey), findsNothing);
      final initialPlayRect = tester.getRect(
        find.byKey(const Key('play_stop_button')),
      );

      // Enable physical metronome style in Settings -> Appearance card
      await tester.tap(find.byKey(const Key('rail_destination_settings')));
      await tester.pumpAndSettle();

      final styleSwitch = find.byKey(
        const Key('physical_metronome_style_switch'),
      );
      await tester.ensureVisible(styleSwitch);
      await tester.tap(styleSwitch);
      await tester.pumpAndSettle();

      // Return to Metronome: vertical slider appears on the right by default
      await tester.tap(find.byKey(const Key('rail_destination_metronome')));
      await tester.pumpAndSettle();

      expect(find.byKey(BpmControlSection.classicSectionKey), findsNothing);
      expect(find.byKey(BpmControlSection.verticalSliderKey), findsOneWidget);
      final rightHeroRect = tester.getRect(
        find.byKey(BpmControlSection.heroDisplayKey),
      );
      final rightSliderRect = tester.getRect(
        find.byKey(BpmControlSection.verticalSliderKey),
      );
      check(rightSliderRect.left >= rightHeroRect.right).isTrue();

      // Switch slider position to Left in Settings -> Appearance card
      await tester.tap(find.byKey(const Key('rail_destination_settings')));
      await tester.pumpAndSettle();

      final leftOption = find.byKey(const Key('bpm_slider_position_left'));
      await tester.ensureVisible(leftOption);
      await tester.tap(leftOption);
      await tester.pumpAndSettle();

      // Return to Metronome and confirm slider moved left while Play stayed fixed
      await tester.tap(find.byKey(const Key('rail_destination_metronome')));
      await tester.pumpAndSettle();

      final swappedHeroRect = tester.getRect(
        find.byKey(BpmControlSection.heroDisplayKey),
      );
      final swappedSliderRect = tester.getRect(
        find.byKey(BpmControlSection.verticalSliderKey),
      );
      final swappedPlayRect = tester.getRect(
        find.byKey(const Key('play_stop_button')),
      );

      check(swappedSliderRect.right <= swappedHeroRect.left).isTrue();
      check(swappedPlayRect.left).equals(initialPlayRect.left);

      // Disable physical metronome style -> returns to classic horizontal layout
      await tester.tap(find.byKey(const Key('rail_destination_settings')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(styleSwitch);
      await tester.tap(styleSwitch);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('rail_destination_metronome')));
      await tester.pumpAndSettle();
      expect(find.byKey(BpmControlSection.classicSectionKey), findsOneWidget);
      expect(find.byKey(BpmControlSection.verticalSliderKey), findsNothing);

      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pump();
    },
  );
}
