import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/core/widgets/metronome_logo.dart';

void main() {
  group('MetronomeLogoColors', () {
    test('brandLight derives colors from AppTheme.lightTheme', () {
      final scheme = AppTheme.lightTheme.colorScheme;
      final brand = MetronomeLogoColors.brandLight();

      check(brand.backgroundColor).equals(scheme.surfaceContainerLow);
      check(brand.bodyColor).equals(scheme.onPrimaryContainer);
      check(brand.windowColor).equals(scheme.primary);
      check(brand.scaleColor)
          .equals(scheme.primaryContainer.withValues(alpha: 0.65));
      check(brand.rodColor).equals(scheme.tertiary);
      check(brand.weightColor).equals(scheme.primaryContainer);
      check(brand.shadowColor).equals(scheme.shadow.withValues(alpha: 0.14));
    });

    test(
      'fromColorScheme adapts body and window colors between light and dark',
      () {
        final light = MetronomeLogoColors.fromColorScheme(
          AppTheme.lightTheme.colorScheme,
        );
        final dark = MetronomeLogoColors.fromColorScheme(
          AppTheme.darkTheme.colorScheme,
        );

        check(light.bodyColor)
            .equals(AppTheme.lightTheme.colorScheme.onPrimaryContainer);
        check(light.windowColor)
            .equals(AppTheme.lightTheme.colorScheme.primary);
        check(light.rodColor).equals(AppTheme.lightTheme.colorScheme.tertiary);
        check(dark.bodyColor).equals(AppTheme.darkTheme.colorScheme.primary);
        check(dark.windowColor)
            .equals(AppTheme.darkTheme.colorScheme.primaryContainer);
        check(dark.rodColor).equals(AppTheme.darkTheme.colorScheme.tertiary);
        check(light == dark).isFalse();
      },
    );

    test(
      'monochrome omits window, scale, and shadow for hollow silhouette',
      () {
        final mono = MetronomeLogoColors.monochrome(color: Colors.white);

        check(mono.backgroundColor).isNull();
        check(mono.windowColor).isNull();
        check(mono.scaleColor).isNull();
        check(mono.shadowColor).isNull();
        check(mono.bodyColor).equals(Colors.white);
        check(mono.rodColor).equals(Colors.white);
        check(mono.weightColor).equals(Colors.white);
        check(mono).equals(MetronomeLogoColors.monochrome(color: Colors.white));
        check(
          mono.hashCode,
        ).equals(MetronomeLogoColors.monochrome(color: Colors.white).hashCode);
      },
    );
  });

  group('MetronomeLogoPainter', () {
    test(
      'shouldRepaint returns true only when paint configuration changes',
      () {
        final colors = MetronomeLogoColors.brandLight();
        final base = MetronomeLogoPainter(colors: colors);
        final same = MetronomeLogoPainter(
          colors: MetronomeLogoColors.brandLight(),
        );
        final differentBg = MetronomeLogoPainter(
          colors: colors,
          showBackground: true,
        );
        final differentSafeZone = MetronomeLogoPainter(
          colors: colors,
          adaptiveSafeZone: true,
        );
        final differentColors = MetronomeLogoPainter(
          colors: MetronomeLogoColors.monochrome(),
        );

        check(base.shouldRepaint(same)).isFalse();
        check(base.shouldRepaint(differentBg)).isTrue();
        check(base.shouldRepaint(differentSafeZone)).isTrue();
        check(base.shouldRepaint(differentColors)).isTrue();
      },
    );
  });

  group('MetronomeLogo widget', () {
    testWidgets('renders with CustomPaint in light and dark themes', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Center(
            child: MetronomeLogo(
              key: Key('logo_light'),
              size: 72,
              showBackground: true,
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('logo_light')), findsOneWidget);
      expect(find.byType(ClipRRect), findsOneWidget);
      final paintFinder = find.descendant(
        of: find.byKey(const Key('logo_light')),
        matching: find.byType(CustomPaint),
      );
      expect(paintFinder, findsOneWidget);

      final customPaint = tester.widget<CustomPaint>(paintFinder);
      final painter = customPaint.painter! as MetronomeLogoPainter;
      check(painter.colors).equals(
        MetronomeLogoColors.fromColorScheme(AppTheme.lightTheme.colorScheme),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Center(
            child: MetronomeLogo(
              key: Key('logo_dark'),
              size: 48,
              adaptiveSafeZone: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final darkPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byKey(const Key('logo_dark')),
          matching: find.byType(CustomPaint),
        ),
      );
      final darkPainter = darkPaint.painter! as MetronomeLogoPainter;
      check(darkPainter.adaptiveSafeZone).isTrue();
      check(darkPainter.colors).equals(
        MetronomeLogoColors.fromColorScheme(AppTheme.darkTheme.colorScheme),
      );
    });
  });
}
