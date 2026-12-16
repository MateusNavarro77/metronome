import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('AppTheme', () {
    test('exposes seed color 0xFF00FF41', () {
      check(AppTheme.seedColor).equals(const Color(0xFF00FF41));
    });

    test(
      'builds light and dark Flutter ThemeData with Comfortaa typography',
      () {
        final light = AppTheme.lightTheme;
        final dark = AppTheme.darkTheme;

        check(light.brightness).equals(Brightness.light);
        check(dark.brightness).equals(Brightness.dark);
        check(light.textTheme.bodyMedium?.fontFamily)
            .isNotNull()
            .contains('Comfortaa');
        check(dark.textTheme.bodyMedium?.fontFamily)
            .isNotNull()
            .contains('Comfortaa');
      },
    );

    test('exposes MetronomeDimens defaults', () {
      check(MetronomeDimens.instance.spaceMd).equals(16.0);
    });

    test('bpmNumericStyle uses Nunito with tabular figures feature', () {
      final style = AppTheme.bpmNumericStyle(
        const TextStyle(fontSize: 64, fontWeight: FontWeight.w700),
      );

      check(style.fontFamily).isNotNull().contains('Nunito');
      check(style.fontSize).equals(64);
      check(style.fontWeight).equals(FontWeight.w700);
      check(style.fontFeatures)
          .isNotNull()
          .contains(const FontFeature.tabularFigures());
    });

    testWidgets(
      'MetronomeContextTheme resolves dimens, theme, colorScheme, and textTheme inside MaterialApp',
      (tester) async {
        late MetronomeDimens resolvedDimens;
        late ThemeData resolvedTheme;
        late ColorScheme resolvedColorScheme;
        late TextTheme resolvedTextTheme;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                resolvedDimens = context.dimens;
                resolvedTheme = context.theme;
                resolvedColorScheme = context.colorScheme;
                resolvedTextTheme = context.textTheme;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        check(resolvedDimens).equals(MetronomeDimens.instance);
        check(resolvedTheme.brightness).equals(Brightness.light);
        check(resolvedColorScheme.brightness).equals(Brightness.light);
        check(resolvedTextTheme.bodyMedium?.fontFamily).isNotNull();
      },
    );
  });
}
