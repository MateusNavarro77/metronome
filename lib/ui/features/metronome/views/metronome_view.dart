import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../../../domain/models/bpm_slider_position.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/responsive_page_header.dart';
import '../../presets/views/widgets/preset_editor_sheet.dart';
import '../view_models/metronome_view_model.dart';
import 'widgets/active_setlist_stepper_bar.dart';
import 'widgets/beat_indicator_bar.dart';
import 'widgets/bpm_control_section.dart';
import 'widgets/meter_and_subdivision_section.dart';
import 'widgets/transport_controls_bar.dart';

/// Main Metronome screen implementing Material 3 Expressive theming
/// and all must-have single-screen requirements (UI-01..UI-04, UI-08, UI-09, UI-13, UI-14).
class MetronomeView extends StatefulWidget {
  const MetronomeView({
    super.key,
    required this.viewModel,
    this.usePhysicalMetronomeStyle = false,
    this.bpmSliderPosition = BpmSliderPosition.right,
    this.onOpenSettings,
  });

  final MetronomeViewModel viewModel;
  final bool usePhysicalMetronomeStyle;
  final BpmSliderPosition bpmSliderPosition;
  final VoidCallback? onOpenSettings;

  @override
  State<MetronomeView> createState() => _MetronomeViewState();
}

class _MetronomeViewState extends State<MetronomeView> {
  bool _isSliderFocused = false;

  void _handleSliderFocusChanged(bool focused) {
    if (_isSliderFocused == focused) return;
    setState(() {
      _isSliderFocused = focused;
    });
  }

  Future<void> _onSavePreset(BuildContext context) async {
    final result = await showPresetEditorSheet(
      context,
      initialBpm: widget.viewModel.state.bpm,
      initialTimeSignature: widget.viewModel.state.timeSignature,
      initialSubdivision: widget.viewModel.state.subdivision,
      initialAccentEnabled: widget.viewModel.isAccentEnabled,
      initiallyExpandedParameters: false,
    );
    if (result == null) return;

    final saved = await widget.viewModel.saveCurrentAsPreset(
      name: result.name,
      note: result.note,
      isFavorite: result.isFavorite,
      bpm: result.bpm,
      timeSignature: result.timeSignature,
      subdivision: result.subdivision,
      isAccentEnabled: result.isAccentEnabled,
    );
    if (saved == null || !context.mounted) return;

    final l10n = context.l10n;
    showAppSnackbar(
      context,
      message: l10n.savedPresetSnackbar(saved.displayName(l10n)),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final viewModel = widget.viewModel;

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > context.dimens.wideBreakpoint;
            final isCompactWidth =
                constraints.maxWidth < context.dimens.compactWidthBreakpoint;
            final availableHeight = (constraints.maxHeight - bottomInset).clamp(
              0.0,
              double.infinity,
            );
            final isCompactHeight =
                availableHeight < context.dimens.compactHeightBreakpoint;
            final isExtraCompactHeight =
                availableHeight < context.dimens.extraCompactHeightBreakpoint;
            final isSideBySideTransport =
                constraints.maxWidth >= 480 && availableHeight < 480;
            final gap = isSideBySideTransport
                ? 2.0
                : (isExtraCompactHeight
                      ? context.dimens.spaceXs
                      : (isCompactHeight
                            ? context.dimens.spaceXs + 2
                            : context.dimens.spaceMd));
            final horizontalPadding = isWide
                ? context.dimens.spaceLg
                : (isCompactWidth
                      ? context.dimens.spaceSmPlus4
                      : context.dimens.spaceMd);
            final verticalPadding = isExtraCompactHeight
                ? 2.0
                : (isCompactHeight
                      ? context.dimens.spaceXs
                      : context.dimens.spaceSm);

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: context.dimens.maxContentWidth,
                ),
                child: SingleChildScrollView(
                  physics: _isSliderFocused
                      ? const NeverScrollableScrollPhysics()
                      : const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        verticalPadding,
                        horizontalPadding,
                        bottomInset + verticalPadding,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Section: Header + Visual Pulse Indicator + Compact Rhythm Pill (FR-VIS-01, UI-09)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _HeaderBar(
                                canSavePresets: viewModel.canSavePresets,
                                isCompactWidth: isCompactWidth,
                                onSavePreset: () => _onSavePreset(context),
                                onOpenSettings: widget.onOpenSettings,
                              ),
                              SizedBox(height: gap),
                              BeatIndicatorBar(
                                configListenable:
                                    viewModel.beatIndicatorConfigListenable,
                                currentBeatListenable:
                                    viewModel.currentBeatListenable,
                                currentSubdivisionListenable:
                                    viewModel.currentSubdivisionListenable,
                                tempoListenable: viewModel.tempoListenable,
                                isCompact: isCompactHeight,
                              ),
                              SizedBox(
                                height: isSideBySideTransport
                                    ? 2.0
                                    : (isExtraCompactHeight
                                          ? context.dimens.spaceXs
                                          : context.dimens.spaceSm),
                              ),
                              ValueListenableBuilder<MeterConfigState>(
                                valueListenable: viewModel.meterListenable,
                                builder: (context, meter, _) {
                                  return MeterAndSubdivisionSection(
                                    selectedTimeSignature: meter.timeSignature,
                                    selectedSubdivision: meter.subdivision,
                                    isAccentEnabled: meter.isAccentEnabled,
                                    isCompact: isCompactHeight,
                                    onTimeSignatureSelected:
                                        viewModel.selectTimeSignature,
                                    onSubdivisionSelected:
                                        viewModel.selectSubdivision,
                                    onToggleAccent: viewModel.toggleAccent,
                                  );
                                },
                              ),
                            ],
                          ),
                          SizedBox(height: gap),
                          // Hero BPM Control Section (FR-BPM-01..04, FR-AND-01..02)
                          ValueListenableBuilder<TempoDisplayState>(
                            valueListenable: viewModel.tempoListenable,
                            builder: (context, tempo, _) {
                              return BpmControlSection(
                                bpm: tempo.bpmValue,
                                tempoMarking: tempo.tempoMarking,
                                isCompact: isCompactHeight,
                                isExtraCompact: isExtraCompactHeight,
                                usePhysicalStyle:
                                    widget.usePhysicalMetronomeStyle,
                                sliderPosition: widget.bpmSliderPosition,
                                onAdjustBpm: viewModel.adjustBpm,
                                onStartHoldAdjust:
                                    viewModel.startContinuousBpmAdjustment,
                                onStopHoldAdjust:
                                    viewModel.stopContinuousBpmAdjustment,
                                onSliderChanged: viewModel.setBpm,
                                onSliderFocusChanged: _handleSliderFocusChanged,
                              );
                            },
                          ),
                          SizedBox(height: gap),
                          // Transport Controls (Tap tempo above M3E - | Play/Stop | + Button Group)
                          ValueListenableBuilder<bool>(
                            valueListenable: viewModel.isPlayingListenable,
                            builder: (context, isPlaying, _) {
                              return TransportControlsBar(
                                isPlaying: isPlaying,
                                isCompact: isCompactHeight,
                                isExtraCompact: isExtraCompactHeight,
                                isSideBySide: isSideBySideTransport,
                                bpmBoundsListenable:
                                    viewModel.bpmBoundsListenable,
                                onTogglePlayStop: viewModel.togglePlayStop,
                                onTapTempo: (timestamp) => viewModel
                                    .registerTapTempo(timestamp: timestamp),
                                onAdjustBpm: viewModel.adjustBpm,
                                onStartHoldAdjust:
                                    viewModel.startContinuousBpmAdjustment,
                                onStopHoldAdjust:
                                    viewModel.stopContinuousBpmAdjustment,
                              );
                            },
                          ),
                          ValueListenableBuilder<ActiveSetlistStepperState?>(
                            valueListenable: viewModel.activeSetlistListenable,
                            builder: (context, activeSetlist, _) {
                              if (activeSetlist == null) {
                                return isExtraCompactHeight
                                    ? const SizedBox.shrink()
                                    : SizedBox(height: gap);
                              }
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(height: gap),
                                  ActiveSetlistStepperBar(
                                    setlist: activeSetlist.setlist,
                                    currentPreset: activeSetlist.currentPreset,
                                    currentPosition:
                                        activeSetlist.currentPosition,
                                    totalCount: activeSetlist.totalCount,
                                    canStepPrevious:
                                        activeSetlist.canStepPrevious,
                                    canStepNext: activeSetlist.canStepNext,
                                    hasPendingBarTransition:
                                        activeSetlist.hasPendingBarTransition,
                                    isCompact: isCompactHeight,
                                    onPrevious: viewModel.previousSetlistItem,
                                    onNext: viewModel.nextSetlistItem,
                                    onDeactivate: viewModel.deactivateSetlist,
                                  ),
                                  SizedBox(height: gap),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.canSavePresets,
    required this.isCompactWidth,
    required this.onSavePreset,
    this.onOpenSettings,
  });

  final bool canSavePresets;
  final bool isCompactWidth;
  final VoidCallback onSavePreset;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.metronomeHeader,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.colorScheme.onSurface,
            ),
          ),
        ),
        if (canSavePresets) ...[
          SizedBox(width: context.dimens.spaceSm),
          ResponsiveHeaderActionButton(
            buttonKey: const Key('save_preset_header_button'),
            icon: Icons.bookmark_add_outlined,
            label: l10n.savePresetAction,
            style: ResponsiveHeaderActionStyle.tonal,
            buttonSize: M3EButtonSize.xs,
            iconSize: 18,
            isCompactWidth: isCompactWidth,
            onPressed: onSavePreset,
          ),
        ],
      ],
    );
  }
}
