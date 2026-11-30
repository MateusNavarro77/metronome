import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/core/widgets/metronome_vertical_slider.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('MetronomeVerticalSlider', () {
    Widget buildHarness({
      required int initialValue,
      required ValueChanged<int> onChanged,
      ValueChanged<int>? onAdjust,
      ValueChanged<int>? onStartHoldAdjust,
      VoidCallback? onStopHoldAdjust,
      ValueChanged<bool>? onFocusChanged,
      bool compact = false,
      bool withSpotlight = false,
    }) {
      return _SliderTestHost(
        initialValue: initialValue,
        onChanged: onChanged,
        onAdjust: onAdjust,
        onStartHoldAdjust: onStartHoldAdjust,
        onStopHoldAdjust: onStopHoldAdjust,
        onFocusChanged: onFocusChanged,
        compact: compact,
        withSpotlight: withSpotlight,
      );
    }

    testWidgets(
      'positions increment (+) at top and decrement (−) at bottom of vertical track',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildHarness(initialValue: 120, onChanged: (_) {}),
        );

        final incrementRect = tester.getRect(
          find.byKey(MetronomeVerticalSlider.incrementButtonKey),
        );
        final trackRect = tester.getRect(
          find.byKey(MetronomeVerticalSlider.sliderTrackKey),
        );
        final decrementRect = tester.getRect(
          find.byKey(MetronomeVerticalSlider.decrementButtonKey),
        );

        check(incrementRect.bottom <= trackRect.top).isTrue();
        check(trackRect.bottom <= decrementRect.top).isTrue();
        check(trackRect.height).isGreaterThan(100.0);

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'top (−) and bottom (+) buttons adjust BPM without opening blur overlay',
      (WidgetTester tester) async {
        final adjusted = <int>[];
        final focusEvents = <bool>[];

        await tester.pumpWidget(
          buildHarness(
            initialValue: 120,
            onChanged: (_) {},
            onAdjust: adjusted.add,
            onFocusChanged: focusEvents.add,
          ),
        );

        await tester.tap(
          find.byKey(MetronomeVerticalSlider.decrementButtonKey),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(MetronomeVerticalSlider.incrementButtonKey),
        );
        await tester.pump();

        check(adjusted).deepEquals([-1, 1]);
        check(focusEvents).isEmpty();
        expect(
          find.byKey(MetronomeVerticalSlider.focusOverlayKey),
          findsNothing,
        );
      },
    );

    testWidgets(
      'dragging up increases BPM toward 300 and dragging down decreases BPM toward 30',
      (WidgetTester tester) async {
        var currentBpm = 120;
        final focusEvents = <bool>[];

        await tester.pumpWidget(
          buildHarness(
            initialValue: currentBpm,
            onChanged: (value) => currentBpm = value,
            onFocusChanged: focusEvents.add,
            withSpotlight: true,
          ),
        );

        final trackFinder = find.byKey(MetronomeVerticalSlider.sliderTrackKey);
        final trackRect = tester.getRect(trackFinder);

        // Press near the current weight position (~120 BPM on 300..30 top-down
        // scale) and drag UP -> BPM should increase toward 300.
        final startOffset = Offset(
          trackRect.center.dx,
          trackRect.top +
              21.0 +
              (300 - 120) / 270.0 * (trackRect.height - 42.0),
        );
        final gesture = await tester.startGesture(startOffset);
        await tester.pump(const Duration(milliseconds: 50));

        // Focus overlay with BackdropFilter is immediately active on press.
        expect(
          find.byKey(MetronomeVerticalSlider.focusOverlayKey),
          findsOneWidget,
        );
        expect(find.byType(BackdropFilter), findsOneWidget);
        check(focusEvents.last).isTrue();
        // Zero-jump guarantee when grabbing the weight directly.
        check(currentBpm).equals(120);

        await gesture.moveBy(const Offset(0, -70));
        await tester.pump();
        final bpmAfterUp = currentBpm;
        check(bpmAfterUp).isGreaterThan(120);

        await gesture.moveBy(const Offset(0, 140));
        await tester.pump();
        check(currentBpm).isLessThan(bpmAfterUp);
        check(currentBpm).isLessThan(120);

        await gesture.up();
        await tester.pumpAndSettle();

        // Focus overlay smoothly dismisses on release.
        expect(
          find.byKey(MetronomeVerticalSlider.focusOverlayKey),
          findsNothing,
        );
        check(focusEvents.last).isFalse();
      },
    );

    testWidgets(
      'tapping outside the weight on the track jumps toward tapped BPM',
      (WidgetTester tester) async {
        var currentBpm = 120;

        await tester.pumpWidget(
          buildHarness(
            initialValue: currentBpm,
            onChanged: (value) => currentBpm = value,
          ),
        );

        final trackRect = tester.getRect(
          find.byKey(MetronomeVerticalSlider.sliderTrackKey),
        );

        // Tap near the top of the rod (fast / 300 BPM side).
        await tester.tapAt(Offset(trackRect.center.dx, trackRect.top + 18.0));
        await tester.pumpAndSettle();
        check(currentBpm).isGreaterThan(220);

        // Tap near the bottom of the rod (slow / 30 BPM side).
        await tester.tapAt(
          Offset(trackRect.center.dx, trackRect.bottom - 18.0),
        );
        await tester.pumpAndSettle();
        check(currentBpm).isLessThan(80);
      },
    );

    testWidgets('disables decrement at min (30) and increment at max (300)', (
      WidgetTester tester,
    ) async {
      final adjusted = <int>[];

      await tester.pumpWidget(
        buildHarness(
          initialValue: 30,
          onChanged: (_) {},
          onAdjust: adjusted.add,
        ),
      );
      await tester.tap(find.byKey(MetronomeVerticalSlider.decrementButtonKey));
      await tester.pump();
      check(adjusted).isEmpty();

      await tester.pumpWidget(
        buildHarness(
          initialValue: 300,
          onChanged: (_) {},
          onAdjust: adjusted.add,
        ),
      );
      await tester.tap(find.byKey(MetronomeVerticalSlider.incrementButtonKey));
      await tester.pump();
      check(adjusted).isEmpty();
    });
  });
}

class _SliderTestHost extends StatefulWidget {
  const _SliderTestHost({
    required this.initialValue,
    required this.onChanged,
    this.onAdjust,
    this.onStartHoldAdjust,
    this.onStopHoldAdjust,
    this.onFocusChanged,
    this.compact = false,
    this.withSpotlight = false,
  });

  final int initialValue;
  final ValueChanged<int> onChanged;
  final ValueChanged<int>? onAdjust;
  final ValueChanged<int>? onStartHoldAdjust;
  final VoidCallback? onStopHoldAdjust;
  final ValueChanged<bool>? onFocusChanged;
  final bool compact;
  final bool withSpotlight;

  @override
  State<_SliderTestHost> createState() => _SliderTestHostState();
}

class _SliderTestHostState extends State<_SliderTestHost> {
  final GlobalKey _spotlightKey = GlobalKey();
  late int _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
  }

  @override
  void didUpdateWidget(covariant _SliderTestHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      _value = widget.initialValue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return M3ETheme(
      data: AppTheme.lightThemeData,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.withSpotlight)
                  SizedBox(
                    key: _spotlightKey,
                    width: 140,
                    height: 100,
                    child: Center(child: Text('$_value')),
                  ),
                MetronomeVerticalSlider(
                  value: _value,
                  min: 30,
                  max: 300,
                  compact: widget.compact,
                  decrementSemanticLabel: 'Decrease BPM',
                  incrementSemanticLabel: 'Increase BPM',
                  sliderSemanticLabel: 'BPM slider',
                  sliderSemanticValue: '$_value BPM',
                  spotlightKey: widget.withSpotlight ? _spotlightKey : null,
                  spotlightBuilder: widget.withSpotlight
                      ? (_, liveValue, _) => Center(child: Text('$liveValue'))
                      : null,
                  onFocusChanged: widget.onFocusChanged,
                  onChanged: (next) {
                    setState(() => _value = next);
                    widget.onChanged(next);
                  },
                  onAdjust: (delta) {
                    setState(() => _value = (_value + delta).clamp(30, 300));
                    widget.onAdjust?.call(delta);
                  },
                  onStartHoldAdjust: widget.onStartHoldAdjust ?? (_) {},
                  onStopHoldAdjust: widget.onStopHoldAdjust ?? () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
