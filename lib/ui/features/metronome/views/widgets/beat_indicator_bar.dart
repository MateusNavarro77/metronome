import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/subdivision.dart';
import '../../../../../domain/models/time_signature.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../view_models/metronome_view_model.dart';

/// Frameless visual pulse indicator rendering a continuous Material 3 Expressive
/// organic wave ribbon whose active peaks arch upward with a smooth liquid trail
/// (FR-VIS-01, UI-13).
///
/// Rebuilds are isolated by update frequency:
/// - The outer structure only rebuilds when meter, accent, or playback config changes.
/// - The continuous wave canvas repaints directly via a [CustomPainter] repaint
///   notifier without triggering widget rebuilds on beat ticks.
/// - Each beat number label and subdivision pill only rebuilds when its own
///   active state flips.
class BeatIndicatorBar extends StatelessWidget {
  const BeatIndicatorBar({
    super.key,
    required this.configListenable,
    required this.currentBeatListenable,
    required this.currentSubdivisionListenable,
    this.tempoListenable,
    this.isCompact = false,
  });

  /// Key identifying the continuous wave canvas for widget testing.
  static const Key waveCanvasKey = Key('beat_indicator_wave_canvas');

  /// Fallback BPM used when [tempoListenable] is omitted.
  static const int defaultWaveBpm = 120;

  /// Computes the upward attack duration in seconds scaled inversely to [bpm].
  ///
  /// Targets ~18% of the beat interval (`60 / bpm`), clamped between `40 ms`
  /// (300 BPM) and `180 ms` (30–60 BPM) so fast tempos stay crisp and slow
  /// tempos swell organically.
  static double attackDurationSecondsForBpm(int bpm) {
    final safeBpm = bpm.clamp(30, 300);
    return (0.18 * (60.0 / safeBpm)).clamp(0.040, 0.180);
  }

  /// Computes the downward trail decay duration in seconds scaled inversely to [bpm].
  ///
  /// Targets ~48% of the beat interval (`60 / bpm`), clamped between `110 ms`
  /// and `420 ms` so liquid trails remain proportional without crowding rapid bars.
  static double decayDurationSecondsForBpm(int bpm) {
    final safeBpm = bpm.clamp(30, 300);
    return (0.48 * (60.0 / safeBpm)).clamp(0.110, 0.420);
  }

  final ValueListenable<BeatIndicatorConfigState> configListenable;
  final ValueListenable<int> currentBeatListenable;
  final ValueListenable<int> currentSubdivisionListenable;
  final ValueListenable<TempoDisplayState>? tempoListenable;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<BeatIndicatorConfigState>(
      valueListenable: configListenable,
      builder: (context, config, _) {
        final l10n = context.l10n;
        final timeSignature = config.timeSignature;
        final subdivision = config.subdivision;
        final beatCount = timeSignature.numerator;

        final accents = List<BeatAccent>.generate(
          beatCount,
          (index) => config.isAccentEnabled
              ? timeSignature.accentForBeat(index)
              : BeatAccent.weak,
          growable: false,
        );

        final content = Padding(
          padding: EdgeInsets.symmetric(
            vertical: isCompact ? 2.0 : context.dimens.spaceXs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BeatWaveCanvas(
                key: waveCanvasKey,
                beatCount: beatCount,
                accents: accents,
                isAccentEnabled: config.isAccentEnabled,
                isPlaying: config.isPlaying,
                isCompact: isCompact,
                currentBeatListenable: currentBeatListenable,
                tempoListenable: tempoListenable,
              ),
              SizedBox(height: isCompact ? 4.0 : 6.0),
              SizedBox(
                height: isCompact
                    ? context.dimens.beatLabelHeightCompact
                    : context.dimens.beatLabelHeight,
                child: Row(
                  children: List.generate(beatCount, (index) {
                    return Expanded(
                      child: _ReactiveBeatLabel(
                        index: index,
                        beatCount: beatCount,
                        isDownbeat: accents[index] == BeatAccent.strong,
                        isPlaying: config.isPlaying,
                        isCompact: isCompact,
                        currentBeatListenable: currentBeatListenable,
                      ),
                    );
                  }),
                ),
              ),
              if (subdivision != Subdivision.none) ...[
                SizedBox(
                  height: isCompact
                      ? context.dimens.spaceXs
                      : context.dimens.spaceSm,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(subdivision.pulsesPerBeat, (
                      subIndex,
                    ) {
                      return _ReactiveSubdivisionPill(
                        subIndex: subIndex,
                        isPlaying: config.isPlaying,
                        currentSubdivisionListenable:
                            currentSubdivisionListenable,
                      );
                    }),
                  ),
                ),
              ],
            ],
          ),
        );

        return RepaintBoundary(
          child: ValueListenableBuilder<int>(
            valueListenable: currentBeatListenable,
            child: content,
            builder: (context, currentBeat, child) {
              final displayBeat = currentBeat < 0 ? 1 : currentBeat + 1;
              return Semantics(
                label: config.isPlaying
                    ? l10n.beatIndicatorPlayingSemantics(displayBeat, beatCount)
                    : l10n.beatIndicatorStoppedSemantics(beatCount),
                child: child,
              );
            },
          ),
        );
      },
    );
  }
}

/// Repaint notifier owned by [_BeatWaveCanvasState] so high-frequency liquid
/// decay frames repaint the wave canvas without rebuilding widgets.
class _WaveRepaintNotifier extends ChangeNotifier {
  void markNeedsPaint() => notifyListeners();
}

class _BeatWaveCanvas extends StatefulWidget {
  const _BeatWaveCanvas({
    super.key,
    required this.beatCount,
    required this.accents,
    required this.isAccentEnabled,
    required this.isPlaying,
    required this.isCompact,
    required this.currentBeatListenable,
    this.tempoListenable,
  });

  final int beatCount;
  final List<BeatAccent> accents;
  final bool isAccentEnabled;
  final bool isPlaying;
  final bool isCompact;
  final ValueListenable<int> currentBeatListenable;
  final ValueListenable<TempoDisplayState>? tempoListenable;

  @override
  State<_BeatWaveCanvas> createState() => _BeatWaveCanvasState();
}

class _BeatWaveCanvasState extends State<_BeatWaveCanvas>
    with SingleTickerProviderStateMixin {
  static const double _playBlendDurationSeconds = 0.20;
  static const double _restingDownbeatAmplitude = 0.26;

  final _WaveRepaintNotifier _repaintNotifier = _WaveRepaintNotifier();
  late Ticker _ticker;
  Duration? _lastTickElapsed;

  /// Current eased visual amplitude in `[0.0, 1.0]` per beat, maintained
  /// continuously across attack, decay, and play/stop transitions.
  late List<double> _beatHeights;

  /// Linear blend factor between stopped (`0.0`) and playing (`1.0`) state.
  late double _playBlend;

  int get _activeBeatIndex =>
      widget.isPlaying ? widget.currentBeatListenable.value : -1;

  int get _effectiveBpm =>
      widget.tempoListenable?.value.bpmValue ?? BeatIndicatorBar.defaultWaveBpm;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _playBlend = widget.isPlaying ? 1.0 : 0.0;
    _beatHeights = _initialHeights(
      beatCount: widget.beatCount,
      isPlaying: widget.isPlaying,
      activeBeat: _activeBeatIndex,
    );
    widget.currentBeatListenable.addListener(_onBeatChanged);
  }

  @override
  void didUpdateWidget(covariant _BeatWaveCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.currentBeatListenable != widget.currentBeatListenable) {
      oldWidget.currentBeatListenable.removeListener(_onBeatChanged);
      widget.currentBeatListenable.addListener(_onBeatChanged);
    }

    if (oldWidget.beatCount != widget.beatCount) {
      final resized = List<double>.filled(widget.beatCount, 0.0);
      final copyCount = math.min(oldWidget.beatCount, widget.beatCount);
      for (var i = 0; i < copyCount; i++) {
        resized[i] = _beatHeights[i];
      }
      _beatHeights = resized;
    }

    if (widget.isPlaying != oldWidget.isPlaying) {
      // Smoothly crossfade color and rise/settle peaks from their current state.
      _ensureTicking();
      _repaintNotifier.markNeedsPaint();
    } else if (oldWidget.beatCount != widget.beatCount ||
        oldWidget.isAccentEnabled != widget.isAccentEnabled ||
        oldWidget.isCompact != widget.isCompact) {
      if (widget.isPlaying) {
        _ensureTicking();
      } else if (_beatHeights.isNotEmpty && !_ticker.isActive) {
        _beatHeights[0] = _restingDownbeatAmplitude;
      }
      _repaintNotifier.markNeedsPaint();
    }
  }

  @override
  void dispose() {
    widget.currentBeatListenable.removeListener(_onBeatChanged);
    _ticker.dispose();
    _repaintNotifier.dispose();
    super.dispose();
  }

  List<double> _initialHeights({
    required int beatCount,
    required bool isPlaying,
    required int activeBeat,
  }) {
    final values = List<double>.filled(beatCount, 0.0);
    if (beatCount == 0) return values;
    if (isPlaying) {
      if (activeBeat >= 0 && activeBeat < beatCount) {
        values[activeBeat] = 1.0;
      }
    } else {
      values[0] = _restingDownbeatAmplitude;
    }
    return values;
  }

  void _onBeatChanged() {
    if (!widget.isPlaying) return;
    // Trigger fluid upward attack on the new active beat while previous peaks
    // begin decaying smoothly on the continuous curve.
    _ensureTicking();
    _repaintNotifier.markNeedsPaint();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTickElapsed = null;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final previous = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (previous == null) {
      _repaintNotifier.markNeedsPaint();
      return;
    }

    final dt = ((elapsed - previous).inMicroseconds / 1000000.0).clamp(
      0.0,
      0.05,
    );
    if (dt <= 0) return;

    var needsMoreFrames = false;

    final targetBlend = widget.isPlaying ? 1.0 : 0.0;
    if (_playBlend != targetBlend) {
      final step = dt / _playBlendDurationSeconds;
      if (_playBlend < targetBlend) {
        _playBlend = math.min(targetBlend, _playBlend + step);
      } else {
        _playBlend = math.max(targetBlend, _playBlend - step);
      }
      if (_playBlend != targetBlend) {
        needsMoreFrames = true;
      }
    }

    final bpm = _effectiveBpm;
    final attackDuration = BeatIndicatorBar.attackDurationSecondsForBpm(bpm);
    final decayDuration = BeatIndicatorBar.decayDurationSecondsForBpm(bpm);
    final active = _activeBeatIndex;

    for (var i = 0; i < _beatHeights.length; i++) {
      final double target;
      if (widget.isPlaying) {
        target = i == active ? 1.0 : 0.0;
      } else {
        target = i == 0 ? _restingDownbeatAmplitude : 0.0;
      }

      final current = _beatHeights[i];
      if ((current - target).abs() <= 1e-6) {
        _beatHeights[i] = target;
        continue;
      }

      if (current < target) {
        // Rise along easeOutCubic (`h = 1 - (1 - u)^3`), inverting `current` so
        // interrupted or resting peaks resume upward with zero discontinuity.
        final u = 1.0 - math.pow((1.0 - current).clamp(0.0, 1.0), 1.0 / 3.0);
        final uTarget =
            1.0 - math.pow((1.0 - target).clamp(0.0, 1.0), 1.0 / 3.0);
        final uNext = math.min(uTarget, u + dt / attackDuration);
        if (uNext >= uTarget) {
          _beatHeights[i] = target;
        } else {
          final oneMinus = 1.0 - uNext;
          _beatHeights[i] = 1.0 - oneMinus * oneMinus * oneMinus;
        }
      } else {
        // Decay along a smooth quadratic taper (`h = u^2`) so peaks release
        // naturally from the apex and melt into the baseline.
        final u = math.sqrt(current.clamp(0.0, 1.0));
        final uTarget = math.sqrt(target.clamp(0.0, 1.0));
        final uNext = math.max(uTarget, u - dt / decayDuration);
        if (uNext <= uTarget) {
          _beatHeights[i] = target;
        } else {
          _beatHeights[i] = uNext * uNext;
        }
      }

      if (_beatHeights[i] != target) {
        needsMoreFrames = true;
      }
    }

    _repaintNotifier.markNeedsPaint();

    if (!needsMoreFrames) {
      _ticker.stop();
      _lastTickElapsed = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dimens = context.dimens;
    final height = widget.isCompact
        ? dimens.beatWaveHeightCompact
        : dimens.beatWaveHeight;
    final baseThickness = widget.isCompact
        ? dimens.beatWaveBaseThicknessCompact
        : dimens.beatWaveBaseThickness;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _BeatWavePainter(
          repaint: _repaintNotifier,
          beatCount: widget.beatCount,
          accents: widget.accents,
          isAccentEnabled: widget.isAccentEnabled,
          baseThickness: baseThickness,
          colorScheme: context.colorScheme,
          readHeights: () => _beatHeights,
          readPlayBlend: () => _playBlend,
        ),
      ),
    );
  }
}

/// Paints a continuous solid Material 3 Expressive organic arch ribbon.
///
/// Each active (or decaying) beat lifts both the upper crest and a narrower
/// concave underside arch, reproducing a sculpted wishbone/arch silhouette
/// seamlessly fused into the horizontal baseline.
class _BeatWavePainter extends CustomPainter {
  _BeatWavePainter({
    required super.repaint,
    required this.beatCount,
    required this.accents,
    required this.isAccentEnabled,
    required this.baseThickness,
    required this.colorScheme,
    required this.readHeights,
    required this.readPlayBlend,
  });

  final int beatCount;
  final List<BeatAccent> accents;
  final bool isAccentEnabled;
  final double baseThickness;
  final ColorScheme colorScheme;
  final List<double> Function() readHeights;
  final double Function() readPlayBlend;

  static const double _strongHeightRatio = 1.0;
  static const double _mediumHeightRatio = 0.72;
  static const double _weakHeightRatio = 0.48;
  static const double _uniformHeightRatio = 0.68;

  double _heightRatioForBeat(int index) {
    if (!isAccentEnabled) return _uniformHeightRatio;
    return switch (accents[index]) {
      BeatAccent.strong => _strongHeightRatio,
      BeatAccent.medium => _mediumHeightRatio,
      BeatAccent.weak || BeatAccent.subdivision => _weakHeightRatio,
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || beatCount <= 0) return;

    final heights = readHeights();
    final easedPlayBlend = Curves.easeInOutCubic.transform(
      readPlayBlend().clamp(0.0, 1.0),
    );

    const topPadding = 2.0;
    const bottomPadding = 2.0;
    final baselineBottom = size.height - bottomPadding;
    final baselineTop = baselineBottom - baseThickness;
    final maxLift = math.max(0.0, baselineTop - topPadding);

    final slotWidth = size.width / beatCount;
    final sigmaTop = math
        .min(slotWidth * 0.34, maxLift * 0.72)
        .clamp(7.0, 32.0);
    final sigmaBottom = sigmaTop * 0.66;
    final invTwoSigmaTopSq = 1.0 / (2.0 * sigmaTop * sigmaTop);
    final invTwoSigmaBottomSq = 1.0 / (2.0 * sigmaBottom * sigmaBottom);

    // Precompute effective peak lift per beat; `heights` already holds the
    // eased animation curve values.
    final lifts = List<double>.filled(beatCount, 0.0);
    var maxActiveLift = 0.0;
    for (var i = 0; i < beatCount; i++) {
      final eased = (i < heights.length ? heights[i] : 0.0).clamp(0.0, 1.0);
      if (eased <= 0.0) continue;
      // Blend beat 0 smoothly between its resting strong arch and the active
      // meter ratio (e.g. uniform height when accents are disabled).
      final activeRatio = _heightRatioForBeat(i);
      final ratio = i == 0
          ? ui.lerpDouble(_strongHeightRatio, activeRatio, easedPlayBlend)!
          : activeRatio;
      final lift = eased * maxLift * ratio;
      lifts[i] = lift;
      if (lift > maxActiveLift) {
        maxActiveLift = lift;
      }
    }

    final capRadius = baseThickness / 2.0;
    final xStart = capRadius;
    final xEnd = math.max(xStart, size.width - capRadius);
    final span = xEnd - xStart;
    final sampleCount = (span / 2.5).round().clamp(64, 240);

    final topPoints = List<Offset>.filled(sampleCount + 1, Offset.zero);
    final bottomPoints = List<Offset>.filled(sampleCount + 1, Offset.zero);

    for (var s = 0; s <= sampleCount; s++) {
      final x = xStart + span * (s / sampleCount);
      var topLiftSum = 0.0;
      var bottomLiftSum = 0.0;

      for (var i = 0; i < beatCount; i++) {
        final lift = lifts[i];
        if (lift <= 0.001) continue;
        final cx = (i + 0.5) * slotWidth;
        final dx = x - cx;
        final dxSq = dx * dx;
        if (dxSq > sigmaTop * sigmaTop * 12.0) continue;

        topLiftSum += lift * math.exp(-dxSq * invTwoSigmaTopSq);
        // Narrower concave arch underneath reproduces the sculpted wishbone
        // cavity while keeping the apex lush and the legs flared smoothly.
        bottomLiftSum += lift * 0.46 * math.exp(-dxSq * invTwoSigmaBottomSq);
      }

      final clampedTopLift = topLiftSum.clamp(0.0, maxLift);
      final yTop = baselineTop - clampedTopLift;
      final maxBottomLift = math.max(
        0.0,
        baselineBottom - yTop - baseThickness,
      );
      final clampedBottomLift = bottomLiftSum.clamp(0.0, maxBottomLift);
      final yBottom = baselineBottom - clampedBottomLift;

      topPoints[s] = Offset(x, yTop);
      bottomPoints[s] = Offset(x, yBottom);
    }

    final path = Path()..moveTo(topPoints.first.dx, topPoints.first.dy);
    for (var s = 1; s <= sampleCount; s++) {
      path.lineTo(topPoints[s].dx, topPoints[s].dy);
    }

    // Smooth semicircular right end cap.
    final rightRadius = math.max(
      1.0,
      (bottomPoints.last.dy - topPoints.last.dy) / 2.0,
    );
    path.arcToPoint(
      bottomPoints.last,
      radius: Radius.circular(rightRadius),
      clockwise: true,
    );

    for (var s = sampleCount - 1; s >= 0; s--) {
      path.lineTo(bottomPoints[s].dx, bottomPoints[s].dy);
    }

    // Smooth semicircular left end cap.
    final leftRadius = math.max(
      1.0,
      (bottomPoints.first.dy - topPoints.first.dy) / 2.0,
    );
    path.arcToPoint(
      topPoints.first,
      radius: Radius.circular(leftRadius),
      clockwise: true,
    );
    path.close();

    // Solid M3E tonal vertical gradient: neutral in stopped state, monochromatic
    // primary when playing, with subtle studio-lit sculpting from apex to base.
    final isDark = colorScheme.brightness == Brightness.dark;
    final playingApexColor = colorScheme.primary;
    final playingBaseColor = isDark
        ? Color.lerp(colorScheme.primary, colorScheme.primaryContainer, 0.40)!
        : Color.lerp(
            colorScheme.primary,
            colorScheme.onPrimaryContainer,
            0.22,
          )!;

    final stoppedApexColor = colorScheme.surfaceContainerHighest;
    final stoppedBaseColor = colorScheme.surfaceContainerHigh;

    final apexColor = Color.lerp(
      stoppedApexColor,
      playingApexColor,
      easedPlayBlend,
    )!;
    final baseColor = Color.lerp(
      stoppedBaseColor,
      playingBaseColor,
      easedPlayBlend,
    )!;

    final gradientTop = math.max(
      topPadding,
      baselineTop - math.max(maxActiveLift, baseThickness),
    );
    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..shader = ui.Gradient.linear(
        Offset(0, gradientTop),
        Offset(0, baselineBottom),
        [apexColor, baseColor],
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BeatWavePainter oldDelegate) {
    return oldDelegate.beatCount != beatCount ||
        oldDelegate.isAccentEnabled != isAccentEnabled ||
        oldDelegate.baseThickness != baseThickness ||
        oldDelegate.colorScheme != colorScheme ||
        !listEquals(oldDelegate.accents, accents);
  }
}

class _ReactiveBeatLabel extends StatefulWidget {
  const _ReactiveBeatLabel({
    required this.index,
    required this.beatCount,
    required this.isDownbeat,
    required this.isPlaying,
    required this.isCompact,
    required this.currentBeatListenable,
  });

  final int index;
  final int beatCount;
  final bool isDownbeat;
  final bool isPlaying;
  final bool isCompact;
  final ValueListenable<int> currentBeatListenable;

  @override
  State<_ReactiveBeatLabel> createState() => _ReactiveBeatLabelState();
}

class _ReactiveBeatLabelState extends State<_ReactiveBeatLabel> {
  late bool _isActive;

  bool _computeActive() =>
      widget.isPlaying && widget.currentBeatListenable.value == widget.index;

  @override
  void initState() {
    super.initState();
    _isActive = _computeActive();
    widget.currentBeatListenable.addListener(_onBeatChanged);
  }

  @override
  void didUpdateWidget(covariant _ReactiveBeatLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentBeatListenable != widget.currentBeatListenable) {
      oldWidget.currentBeatListenable.removeListener(_onBeatChanged);
      widget.currentBeatListenable.addListener(_onBeatChanged);
    }
    _isActive = _computeActive();
  }

  @override
  void dispose() {
    widget.currentBeatListenable.removeListener(_onBeatChanged);
    super.dispose();
  }

  void _onBeatChanged() {
    final nextActive = _computeActive();
    if (nextActive != _isActive) {
      setState(() => _isActive = nextActive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDense = widget.beatCount > 8;
    final fontSize = isDense
        ? (widget.isCompact ? 9.5 : 10.5)
        : (widget.isCompact ? 11.0 : 12.0);

    final Color textColor;
    if (_isActive) {
      textColor = context.colorScheme.primary;
    } else if (widget.isDownbeat) {
      textColor = context.colorScheme.onSurface.withValues(alpha: 0.78);
    } else {
      textColor = context.colorScheme.onSurfaceVariant.withValues(alpha: 0.65);
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: isDense ? 0.5 : 2.0),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedDefaultTextStyle(
            duration: _isActive
                ? Duration.zero
                : const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            style: (context.textTheme.labelMedium ?? const TextStyle())
                .copyWith(
                  fontSize: fontSize,
                  letterSpacing: 0,
                  fontWeight: _isActive
                      ? FontWeight.w800
                      : (widget.isDownbeat ? FontWeight.w700 : FontWeight.w500),
                  color: textColor,
                ),
            child: Text(
              '${widget.index + 1}',
              key: Key('beat_label_${widget.index}'),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReactiveSubdivisionPill extends StatefulWidget {
  const _ReactiveSubdivisionPill({
    required this.subIndex,
    required this.isPlaying,
    required this.currentSubdivisionListenable,
  });

  final int subIndex;
  final bool isPlaying;
  final ValueListenable<int> currentSubdivisionListenable;

  @override
  State<_ReactiveSubdivisionPill> createState() =>
      _ReactiveSubdivisionPillState();
}

class _ReactiveSubdivisionPillState extends State<_ReactiveSubdivisionPill> {
  late bool _isActive;

  bool _computeActive() =>
      widget.isPlaying &&
      widget.currentSubdivisionListenable.value == widget.subIndex;

  @override
  void initState() {
    super.initState();
    _isActive = _computeActive();
    widget.currentSubdivisionListenable.addListener(_onSubdivisionChanged);
  }

  @override
  void didUpdateWidget(covariant _ReactiveSubdivisionPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentSubdivisionListenable !=
        widget.currentSubdivisionListenable) {
      oldWidget.currentSubdivisionListenable.removeListener(
        _onSubdivisionChanged,
      );
      widget.currentSubdivisionListenable.addListener(_onSubdivisionChanged);
    }
    _isActive = _computeActive();
  }

  @override
  void dispose() {
    widget.currentSubdivisionListenable.removeListener(_onSubdivisionChanged);
    super.dispose();
  }

  void _onSubdivisionChanged() {
    final nextActive = _computeActive();
    if (nextActive != _isActive) {
      setState(() => _isActive = nextActive);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      key: Key('subdivision_pill_${widget.subIndex}'),
      // Instant attack on pulse onset so visual flash matches acoustic click;
      // smooth decay when advancing to the next subdivision.
      duration: _isActive ? Duration.zero : const Duration(milliseconds: 60),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.symmetric(horizontal: context.dimens.spaceXs),
      width: _isActive
          ? context.dimens.subdivisionPulseActiveWidth
          : context.dimens.subdivisionPulseInactiveWidth,
      height: context.dimens.subdivisionPulseHeight,
      decoration: BoxDecoration(
        color: _isActive
            ? context.colorScheme.primary
            : context.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(context.dimens.radiusFull),
      ),
    );
  }
}
