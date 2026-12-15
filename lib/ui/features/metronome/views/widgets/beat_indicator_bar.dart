import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/subdivision.dart';
import '../../../../../domain/models/time_signature.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../view_models/metronome_view_model.dart';

/// Visual pulse indicator displaying one marker per beat of the bar (FR-VIS-01, UI-13).
///
/// Rebuilds are isolated by update frequency:
/// - The outer card only rebuilds when structural meter/playback config changes.
/// - Accessibility semantics update via `ValueListenableBuilder` reusing the card child.
/// - Each beat capsule and subdivision pill only rebuilds when its own active
///   state flips.
class BeatIndicatorBar extends StatelessWidget {
  const BeatIndicatorBar({
    super.key,
    required this.configListenable,
    required this.currentBeatListenable,
    required this.currentSubdivisionListenable,
    this.isCompact = false,
  });

  final ValueListenable<BeatIndicatorConfigState> configListenable;
  final ValueListenable<int> currentBeatListenable;
  final ValueListenable<int> currentSubdivisionListenable;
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
        final isCompactWidth = context.isCompactWidth;
        final horizontalCardPadding = (beatCount > 8 && isCompactWidth)
            ? context.dimens.spaceSm
            : context.dimens.spaceMd;

        final card = Card(
          elevation: 1,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.dimens.radiusMd),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalCardPadding,
              vertical: isCompact
                  ? context.dimens.spaceSm
                  : context.dimens.spaceMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(beatCount, (index) {
                    final accent = config.isAccentEnabled
                        ? timeSignature.accentForBeat(index)
                        : BeatAccent.weak;
                    final isDownbeat = accent == BeatAccent.strong;
                    final isMedium = accent == BeatAccent.medium;

                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: beatCount > 8
                              ? (isCompactWidth ? 1.0 : 2.0)
                              : context.dimens.spaceXs,
                        ),
                        child: _ReactiveBeatCapsule(
                          index: index,
                          isDownbeat: isDownbeat,
                          isMedium: isMedium,
                          isCompact: isCompact,
                          isPlaying: config.isPlaying,
                          currentBeatListenable: currentBeatListenable,
                        ),
                      ),
                    );
                  }),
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
          ),
        );

        return RepaintBoundary(
          child: ValueListenableBuilder<int>(
            valueListenable: currentBeatListenable,
            child: card,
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

class _ReactiveBeatCapsule extends StatefulWidget {
  const _ReactiveBeatCapsule({
    required this.index,
    required this.isDownbeat,
    required this.isMedium,
    required this.isCompact,
    required this.isPlaying,
    required this.currentBeatListenable,
  });

  final int index;
  final bool isDownbeat;
  final bool isMedium;
  final bool isCompact;
  final bool isPlaying;
  final ValueListenable<int> currentBeatListenable;

  @override
  State<_ReactiveBeatCapsule> createState() => _ReactiveBeatCapsuleState();
}

class _ReactiveBeatCapsuleState extends State<_ReactiveBeatCapsule> {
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
  void didUpdateWidget(covariant _ReactiveBeatCapsule oldWidget) {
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
    return _BeatCapsule(
      beatNumber: widget.index + 1,
      isActive: _isActive,
      isDownbeat: widget.isDownbeat,
      isMedium: widget.isMedium,
      isCompact: widget.isCompact,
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
      // Instant attack on pulse onset so visual flash matches acoustic click;
      // smooth decay when advancing to the next subdivision.
      duration: _isActive ? Duration.zero : const Duration(milliseconds: 50),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.symmetric(horizontal: context.dimens.spaceXs),
      width: _isActive
          ? context.dimens.subdivisionPulseActiveWidth
          : context.dimens.subdivisionPulseInactiveWidth,
      height: context.dimens.subdivisionPulseHeight,
      decoration: BoxDecoration(
        color: _isActive
            ? context.colorScheme.primary
            : context.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(context.dimens.radiusFull),
      ),
    );
  }
}

class _BeatCapsule extends StatelessWidget {
  const _BeatCapsule({
    required this.beatNumber,
    required this.isActive,
    required this.isDownbeat,
    required this.isMedium,
    required this.isCompact,
  });

  final int beatNumber;
  final bool isActive;
  final bool isDownbeat;
  final bool isMedium;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final Color fillColor;
    final Color activeLabelColor;
    if (isActive) {
      if (isDownbeat) {
        fillColor = context.colorScheme.primary;
        activeLabelColor = context.colorScheme.onPrimary;
      } else if (isMedium) {
        fillColor = context.colorScheme.tertiary;
        activeLabelColor = context.colorScheme.onTertiary;
      } else {
        fillColor = context.colorScheme.secondary;
        activeLabelColor = context.colorScheme.onSecondary;
      }
    } else {
      fillColor = isDownbeat
          ? context.colorScheme.surfaceContainerHighest
          : context.colorScheme.surfaceContainerHigh;
      activeLabelColor = context.colorScheme.onPrimary;
    }

    // Distinguish Beat 1 by height/shape as well as color (FR-VIS-01, UI-13)
    final double targetHeight = isCompact
        ? (isDownbeat
              ? (isActive
                    ? context.dimens.beatCapsuleActiveDownbeatCompact
                    : context.dimens.beatCapsuleInactiveDownbeatCompact)
              : (isActive
                    ? context.dimens.beatCapsuleActiveRegularCompact
                    : context.dimens.beatCapsuleInactiveRegularCompact))
        : (isDownbeat
              ? (isActive
                    ? context.dimens.beatCapsuleActiveDownbeat
                    : context.dimens.beatCapsuleInactiveDownbeat)
              : (isActive
                    ? context.dimens.beatCapsuleActiveRegular
                    : context.dimens.beatCapsuleInactiveRegular));

    return SizedBox(
      height: isCompact
          ? context.dimens.beatPillContainerHeightCompact
          : context.dimens.beatPillContainerHeight,
      child: Center(
        child: AnimatedContainer(
          // Instant 0 ms attack on beat onset eliminates visual lag behind the
          // percussive click; smooth decay after the beat moves on.
          duration: isActive
              ? Duration.zero
              : const Duration(milliseconds: 100),
          curve: Curves.easeOutCubic,
          height: targetHeight,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: isDownbeat
                ? BorderRadius.circular(context.dimens.radiusSm)
                : BorderRadius.circular(context.dimens.radiusFull),
            boxShadow: isActive && isDownbeat
                ? [
                    BoxShadow(
                      color: context.colorScheme.primary.withValues(
                        alpha: 0.28,
                      ),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$beatNumber',
                  style: context.textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    letterSpacing: 0,
                    color: isActive
                        ? activeLabelColor
                        : (isDownbeat
                              ? context.colorScheme.onSurface
                              : context.colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
