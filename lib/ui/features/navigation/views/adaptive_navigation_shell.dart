import 'dart:async';

import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:provider/provider.dart';

import '../../../../domain/models/bpm_slider_position.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../metronome/view_models/metronome_view_model.dart';
import '../../metronome/views/metronome_view.dart';
import '../../preferences/view_models/preferences_view_model.dart';
import '../../preferences/views/preferences_view.dart';
import '../../presets/views/presets_view.dart';
import '../../setlists/views/setlists_view.dart';

/// Top-level adaptive navigation shell providing responsive layout switching
/// between [M3EFabHorizontalFloatingToolbar] (portrait) and [NavigationRail] (landscape / wide screen),
/// retaining page state via [IndexedStack] with smooth animated transitions and
/// exposing a persistent Play/Stop [M3EFab] across every destination.
class AdaptiveNavigationShell extends StatefulWidget {
  const AdaptiveNavigationShell({
    super.key,
    required this.metronomeViewModel,
    this.initialIndex = 0,
    this.focusMetronomeRequests,
  });

  final MetronomeViewModel metronomeViewModel;
  final int initialIndex;
  final Stream<void>? focusMetronomeRequests;

  @override
  State<AdaptiveNavigationShell> createState() =>
      _AdaptiveNavigationShellState();
}

class _AdaptiveNavigationShellState extends State<AdaptiveNavigationShell>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  late final AnimationController _transitionController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  StreamSubscription<void>? _focusSubscription;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _focusSubscription = widget.focusMetronomeRequests?.listen((_) {
      if (!mounted || _currentIndex == 0) return;
      setState(() {
        _currentIndex = 0;
      });
      _transitionController.forward(from: 0.0);
    });
    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    final curvedAnimation = CurvedAnimation(
      parent: _transitionController,
      curve: Curves.easeOutCubic,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(curvedAnimation);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.02),
      end: Offset.zero,
    ).animate(curvedAnimation);

    _transitionController.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant AdaptiveNavigationShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusMetronomeRequests != widget.focusMetronomeRequests) {
      _focusSubscription?.cancel();
      _focusSubscription = widget.focusMetronomeRequests?.listen((_) {
        if (!mounted || _currentIndex == 0) return;
        setState(() {
          _currentIndex = 0;
        });
        _transitionController.forward(from: 0.0);
      });
    }
  }

  @override
  void dispose() {
    _focusSubscription?.cancel();
    _transitionController.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    HapticFeedback.selectionClick();
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
    _transitionController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = orientation == Orientation.landscape;
        final isWide = constraints.maxWidth > 600;
        final useRail = isLandscape || isWide;

        final l10n = context.l10n;
        final destinations = [
          _NavigationItem(
            index: 0,
            label: l10n.navMetronome,
            icon: Icons.speed_outlined,
            selectedIcon: Icons.speed,
            railKey: const Key('rail_destination_metronome'),
          ),
          _NavigationItem(
            index: 1,
            label: l10n.navPresets,
            icon: Icons.tune_outlined,
            selectedIcon: Icons.tune_rounded,
            railKey: const Key('rail_destination_presets'),
          ),
          _NavigationItem(
            index: 2,
            label: l10n.navSetlists,
            icon: Icons.queue_music_outlined,
            selectedIcon: Icons.queue_music_rounded,
            railKey: const Key('rail_destination_setlists'),
          ),
          _NavigationItem(
            index: 3,
            label: l10n.navSettings,
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings_rounded,
            railKey: const Key('rail_destination_settings'),
          ),
        ];

        final usePhysicalMetronomeStyle = context
            .select<PreferencesViewModel, bool>(
              (vm) => vm.usePhysicalMetronomeStyle,
            );
        final bpmSliderPosition = context
            .select<PreferencesViewModel, BpmSliderPosition>(
              (vm) => vm.bpmSliderPosition,
            );

        final content = FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: IndexedStack(
              index: _currentIndex,
              children: [
                MetronomeView(
                  viewModel: widget.metronomeViewModel,
                  usePhysicalMetronomeStyle: usePhysicalMetronomeStyle,
                  bpmSliderPosition: bpmSliderPosition,
                  onOpenSettings: () => _onDestinationSelected(3),
                ),
                PresetsView(
                  onNavigateToMetronome: () => _onDestinationSelected(0),
                ),
                SetlistsView(
                  onNavigateToMetronome: () => _onDestinationSelected(0),
                ),
                const PreferencesView(showBackButton: false),
              ],
            ),
          ),
        );

        if (useRail) {
          return Scaffold(
            backgroundColor: context.colorScheme.surface,
            body: SafeArea(
              bottom: false,
              top: false,
              child: Row(
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable:
                        widget.metronomeViewModel.isPlayingListenable,
                    builder: (context, isPlaying, _) {
                      final fabIcon = isPlaying
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded;
                      final fabSemantics = isPlaying
                          ? l10n.stopMetronomeSemantics
                          : l10n.startMetronomeSemantics;
                      final fabColor = isPlaying
                          ? M3EFabColor.tertiary
                          : M3EFabColor.primary;
                      return NavigationRail(
                        key: const Key('adaptive_navigation_rail'),
                        groupAlignment: 0.0,
                        labelType: NavigationRailLabelType.selected,
                        selectedIndex: _currentIndex,
                        onDestinationSelected: _onDestinationSelected,
                        leading: Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 8),
                          child: M3EFab(
                            icon: Icon(
                              fabIcon,
                              key: const Key('rail_play_stop_fab_icon'),
                            ),
                            tooltip: fabSemantics,
                            color: fabColor,
                            onPressed: widget.metronomeViewModel.togglePlayStop,
                          ),
                        ),
                        destinations: destinations.map((item) {
                          return NavigationRailDestination(
                            icon: Icon(item.icon, key: item.railKey),
                            selectedIcon: Icon(item.selectedIcon),
                            label: Text(item.label),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const VerticalDivider(thickness: 1, width: 1),
                  Expanded(child: content),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: context.colorScheme.surface,
          extendBody: true,
          body: content,
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1.0,
                child: M3EFabHorizontalFloatingToolbar(
                  key: const Key('adaptive_navigation_toolbar'),
                  expanded: true,
                  fabPosition: M3EFloatingToolbarHorizontalFabPosition.end,
                  floatingActionButton: ValueListenableBuilder<bool>(
                    valueListenable:
                        widget.metronomeViewModel.isPlayingListenable,
                    builder: (context, isPlaying, _) {
                      final fabIcon = isPlaying
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded;
                      final fabSemantics = isPlaying
                          ? l10n.stopMetronomeSemantics
                          : l10n.startMetronomeSemantics;
                      final fabColor = isPlaying
                          ? M3EFabColor.tertiary
                          : M3EFabColor.primary;
                      return M3EFab(
                        key: const Key('toolbar_play_stop_fab'),
                        icon: Icon(
                          fabIcon,
                          key: const Key('toolbar_play_stop_fab_icon'),
                        ),
                        tooltip: fabSemantics,
                        color: fabColor,
                        onPressed: widget.metronomeViewModel.togglePlayStop,
                      );
                    },
                  ),
                  content: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: destinations.map((item) {
                      final isSelected = item.index == _currentIndex;
                      return Semantics(
                        label: item.label,
                        button: true,
                        selected: isSelected,
                        excludeSemantics: true,
                        child: IconButton(
                          icon: Icon(
                            isSelected ? item.selectedIcon : item.icon,
                          ),
                          color: isSelected
                              ? context.colorScheme.onSecondaryContainer
                              : context.colorScheme.onSurfaceVariant,
                          style: isSelected
                              ? IconButton.styleFrom(
                                  backgroundColor:
                                      context.colorScheme.secondaryContainer,
                                )
                              : null,
                          tooltip: item.label,
                          onPressed: () => _onDestinationSelected(item.index),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.railKey,
  });

  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Key railKey;
}
