import 'package:flutter/foundation.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:provider/provider.dart';

import '../../../../data/services/app_info_service.dart';
import '../../../../data/services/background_playback_service.dart';
import '../../../../domain/models/app_language.dart';
import '../../../../domain/models/app_theme_mode.dart';
import '../../../../domain/models/bpm_slider_position.dart';
import '../../../../domain/models/metronome_sound.dart';
import '../../../../domain/models/sound_settings.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/metronome_logo.dart';
import '../view_models/preferences_view_model.dart';

/// Preferences and settings screen using Material 3 Expressive theming
/// (FR-CFG-04, FR-SND-01..08, UI-05).
class PreferencesView extends StatelessWidget {
  const PreferencesView({
    super.key,
    this.showBackButton,
    this.showBackgroundPlaybackOption = !kIsWeb,
  });

  /// Explicit flag to control back button visibility.
  /// When omitted, checks [Navigator.canPop].
  final bool? showBackButton;

  /// Whether to show the mobile background-playback notification toggle.
  /// Defaults to `false` on Web where native media notifications do not apply.
  final bool showBackgroundPlaybackOption;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.read<PreferencesViewModel>();
    final canPop = showBackButton ?? (ModalRoute.of(context)?.canPop ?? false);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.dimens.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.dimens.spaceMd,
                context.dimens.spaceSm,
                context.dimens.spaceMd,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PreferencesHeader(canPop: canPop),
                  SizedBox(height: context.dimens.spaceMd),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.only(
                        bottom: bottomInset + context.dimens.spaceMd,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SectionHeader(
                            key: const Key('appearance_section_header'),
                            icon: Icons.palette_outlined,
                            title: l10n.appearanceSectionHeader,
                          ),
                          SizedBox(height: context.dimens.spaceSm),
                          _AppearanceSectionCard(viewModel: viewModel),
                          SizedBox(height: context.dimens.spaceLg),
                          _SectionHeader(
                            key: const Key('language_section_header'),
                            icon: Icons.language_rounded,
                            title: l10n.languageSectionHeader,
                          ),
                          SizedBox(height: context.dimens.spaceSm),
                          ValueListenableBuilder<AppLanguage>(
                            valueListenable: viewModel.languageListenable,
                            builder: (context, language, _) {
                              return _DropdownSectionCard<AppLanguage>(
                                cardKey: const Key('language_section_card'),
                                dropdownKey: const Key('language_dropdown'),
                                description: l10n.languageDescription,
                                prefixIcon: const Icon(Icons.translate_rounded),
                                value: language,
                                items: AppLanguage.values
                                    .map(
                                      (lang) => M3EDropdownItem<AppLanguage>(
                                        label: lang.localizedLabel(l10n),
                                        value: lang,
                                        selected: lang == language,
                                      ),
                                    )
                                    .toList(),
                                onChanged: viewModel.setLanguage,
                              );
                            },
                          ),
                          SizedBox(height: context.dimens.spaceLg),
                          _SectionHeader(
                            key: const Key('sounds_section_header'),
                            icon: Icons.equalizer_rounded,
                            title: l10n.soundsSectionHeader,
                          ),
                          SizedBox(height: context.dimens.spaceSm),
                          _SoundsSectionCard(viewModel: viewModel),
                          SizedBox(height: context.dimens.spaceLg),
                          _SectionHeader(
                            key: const Key('playback_section_header'),
                            icon: Icons.play_circle_outline_rounded,
                            title: l10n.playbackSectionHeader,
                          ),
                          SizedBox(height: context.dimens.spaceSm),
                          _PlaybackSectionCard(
                            viewModel: viewModel,
                            showBackgroundPlaybackOption:
                                showBackgroundPlaybackOption,
                          ),
                          SizedBox(height: context.dimens.spaceLg),
                          _SectionHeader(
                            key: const Key('about_section_header'),
                            icon: Icons.info_outline_rounded,
                            title: l10n.aboutSectionHeader,
                          ),
                          SizedBox(height: context.dimens.spaceSm),
                          _AboutSectionCard(viewModel: viewModel),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferencesHeader extends StatelessWidget {
  const _PreferencesHeader({required this.canPop});

  final bool canPop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        if (canPop) ...[
          M3EIconButton(
            key: const Key('preferences_back_button'),
            variant: M3EIconButtonVariant.standard,
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: l10n.backToMetronomeTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Text(
              l10n.preferencesHeader,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 48.0),
        ] else ...[
          Expanded(
            child: Text(
              l10n.preferencesHeader,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({super.key, required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.dimens.spaceXs),
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.colorScheme.primary),
          SizedBox(width: context.dimens.spaceSm),
          Expanded(
            child: Text(
              title,
              style: context.textTheme.titleSmall?.copyWith(
                color: context.colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceSectionCard extends StatelessWidget {
  const _AppearanceSectionCard({required this.viewModel});

  final PreferencesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ValueListenableBuilder<AppearancePreferencesState>(
      valueListenable: viewModel.appearanceStateListenable,
      builder: (context, appearance, _) {
        final usePhysicalStyle = appearance.usePhysicalMetronomeStyle;
        final selectedPosition = appearance.bpmSliderPosition;
        final themeMode = appearance.themeMode;

        return M3ECard(
          key: const Key('appearance_section_card'),
          variant: M3ECardVariant.elevated,
          padding: EdgeInsets.all(context.dimens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.appearanceDescription,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              SizedBox(height: context.dimens.spaceMd),
              _SingleSelectDropdown<AppThemeMode>(
                dropdownKey: const Key('theme_mode_dropdown'),
                prefixIcon: Icon(switch (themeMode) {
                  AppThemeMode.system => Icons.brightness_auto_rounded,
                  AppThemeMode.light => Icons.light_mode_rounded,
                  AppThemeMode.dark => Icons.dark_mode_rounded,
                }),
                value: themeMode,
                items: AppThemeMode.values
                    .map(
                      (mode) => M3EDropdownItem<AppThemeMode>(
                        label: mode.localizedLabel(l10n),
                        value: mode,
                        selected: mode == themeMode,
                      ),
                    )
                    .toList(),
                onChanged: viewModel.setThemeMode,
              ),
              SizedBox(height: context.dimens.spaceMd),
              const Divider(height: 1),
              SizedBox(height: context.dimens.spaceSmPlus4),
              Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: usePhysicalStyle
                        ? context.colorScheme.primary
                        : context.colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(width: context.dimens.spaceSmPlus4),
                  Expanded(
                    child: Text(
                      l10n.physicalMetronomeStyleTitle,
                      style: context.textTheme.titleSmall?.copyWith(
                        color: context.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(width: context.dimens.spaceSm),
                  M3ESwitch(
                    key: const Key('physical_metronome_style_switch'),
                    value: usePhysicalStyle,
                    onChanged: viewModel.setUsePhysicalMetronomeStyle,
                    semanticLabel: l10n.physicalMetronomeStyleTitle,
                  ),
                ],
              ),
              AnimatedSize(
                duration: M3EMotion.medium1,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: usePhysicalStyle
                    ? Column(
                        key: const Key('bpm_slider_position_section'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: context.dimens.spaceSmPlus4),
                          const Divider(height: 1),
                          SizedBox(height: context.dimens.spaceMd),
                          Text(
                            l10n.bpmSliderPositionTitle,
                            style: context.textTheme.titleSmall?.copyWith(
                              color: context.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: context.dimens.spaceXs),
                          Text(
                            l10n.bpmSliderPositionSubtitle,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(height: context.dimens.spaceSmPlus4),
                          Row(
                            children: [
                              Expanded(
                                child: _SliderPositionTile(
                                  position: BpmSliderPosition.left,
                                  isSelected:
                                      selectedPosition ==
                                      BpmSliderPosition.left,
                                  onTap: () => viewModel.setBpmSliderPosition(
                                    BpmSliderPosition.left,
                                  ),
                                ),
                              ),
                              SizedBox(width: context.dimens.spaceSm),
                              Expanded(
                                child: _SliderPositionTile(
                                  position: BpmSliderPosition.right,
                                  isSelected:
                                      selectedPosition ==
                                      BpmSliderPosition.right,
                                  onTap: () => viewModel.setBpmSliderPosition(
                                    BpmSliderPosition.right,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SliderPositionTile extends StatelessWidget {
  const _SliderPositionTile({
    required this.position,
    required this.isSelected,
    required this.onTap,
  });

  final BpmSliderPosition position;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = position.localizedLabel(l10n);
    final foreground = isSelected
        ? context.colorScheme.onSecondaryContainer
        : context.colorScheme.onSurface;
    final subtleForeground = isSelected
        ? context.colorScheme.onSecondaryContainer.withValues(alpha: 0.78)
        : context.colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${l10n.bpmSliderPositionTitle}: $label',
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: context.dimens.minTouchTarget),
        child: M3ECard(
          key: Key('bpm_slider_position_${position.code}'),
          variant: isSelected ? M3ECardVariant.filled : M3ECardVariant.outlined,
          color: isSelected ? context.colorScheme.secondaryContainer : null,
          padding: EdgeInsets.symmetric(
            horizontal: context.dimens.spaceSmPlus4,
            vertical: context.dimens.spaceSmPlus2,
          ),
          onPressed: onTap,
          child: Row(
            children: [
              _SliderSideGlyph(
                position: position,
                color: foreground,
                accentColor: isSelected
                    ? context.colorScheme.primary
                    : subtleForeground,
              ),
              SizedBox(width: context.dimens.spaceSm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: context.textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
              SizedBox(width: context.dimens.spaceXs),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: context.colorScheme.primary,
                )
              else
                Icon(
                  Icons.circle_outlined,
                  size: 18,
                  color: subtleForeground.withValues(alpha: 0.45),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact visual preview showing the vertical pendulum slider on either the
/// left or right edge beside the BPM display placeholder.
class _SliderSideGlyph extends StatelessWidget {
  const _SliderSideGlyph({
    required this.position,
    required this.color,
    required this.accentColor,
  });

  final BpmSliderPosition position;
  final Color color;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final sliderBar = SizedBox(
      width: 6,
      height: 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 2,
            height: 16,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          Container(
            width: 6,
            height: 7,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );

    final bpmPlaceholder = Container(
      width: 11,
      height: 10,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(3),
      ),
    );

    return SizedBox(
      width: 22,
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: position == BpmSliderPosition.left
            ? [sliderBar, const SizedBox(width: 3), bpmPlaceholder]
            : [bpmPlaceholder, const SizedBox(width: 3), sliderBar],
      ),
    );
  }
}

class _DropdownSectionCard<T> extends StatelessWidget {
  const _DropdownSectionCard({
    required this.cardKey,
    required this.dropdownKey,
    required this.description,
    required this.prefixIcon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final Key cardKey;
  final Key dropdownKey;
  final String description;
  final Widget prefixIcon;
  final T value;
  final List<M3EDropdownItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return M3ECard(
      key: cardKey,
      variant: M3ECardVariant.elevated,
      padding: EdgeInsets.all(context.dimens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            description,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          SizedBox(height: context.dimens.spaceMd),
          _SingleSelectDropdown<T>(
            dropdownKey: dropdownKey,
            prefixIcon: prefixIcon,
            value: value,
            items: items,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SingleSelectDropdown<T> extends StatefulWidget {
  const _SingleSelectDropdown({
    required this.dropdownKey,
    required this.prefixIcon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final Key dropdownKey;
  final Widget prefixIcon;
  final T value;
  final List<M3EDropdownItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  State<_SingleSelectDropdown<T>> createState() =>
      _SingleSelectDropdownState<T>();
}

class _SingleSelectDropdownState<T> extends State<_SingleSelectDropdown<T>> {
  late final M3EDropdownController<T> _controller;
  bool _restoringSelection = false;

  @override
  void initState() {
    super.initState();
    _controller = M3EDropdownController<T>();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSelectionChanged(List<M3EDropdownItem<T>> selected) {
    if (_restoringSelection) return;
    if (selected.isEmpty) {
      // M3EDropdownController.toggleOnly toggles off when tapping the active item;
      // keep single-select preferences non-empty.
      _restoringSelection = true;
      _controller.selectWhere((item) => item.value == widget.value);
      _restoringSelection = false;
      return;
    }
    widget.onChanged(selected.first.value);
  }

  @override
  Widget build(BuildContext context) {
    return M3EDropdownMenu<T>(
      key: widget.dropdownKey,
      controller: _controller,
      items: widget.items,
      singleSelect: true,
      showChipAnimation: false,
      containerRadius: context.dimens.radiusDefault,
      fieldStyle: M3EDropdownFieldStyle(
        prefixIcon: widget.prefixIcon,
        backgroundColor: context.colorScheme.surfaceContainerLow,
        foregroundColor: context.colorScheme.onSurface,
        borderRadius: BorderRadius.circular(context.dimens.radiusDefault),
        border: BorderSide(color: context.colorScheme.outlineVariant),
        focusedBorder: BorderSide(
          color: context.colorScheme.primary,
          width: 1.5,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: context.dimens.spaceMd,
          vertical: context.dimens.spaceSmPlus2,
        ),
      ),
      dropdownStyle: M3EDropdownPanelStyle(
        containerRadius: context.dimens.radiusDefault,
        backgroundColor: context.colorScheme.surfaceContainerHigh,
      ),
      onSelectionChanged: _handleSelectionChanged,
    );
  }
}

class _SoundsSectionCard extends StatelessWidget {
  const _SoundsSectionCard({required this.viewModel});

  final PreferencesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return M3ECard(
      key: const Key('sounds_section_card'),
      variant: M3ECardVariant.elevated,
      padding: EdgeInsets.all(context.dimens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.soundsDescription,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          SizedBox(height: context.dimens.spaceMd),
          ValueListenableBuilder<MetronomeSound>(
            valueListenable: viewModel.selectedSoundListenable,
            builder: (context, selectedSound, _) {
              return _SoundTimbreGrid(
                selectedSound: selectedSound,
                onSelected: viewModel.selectSound,
              );
            },
          ),
          SizedBox(height: context.dimens.spaceMd),
          const Divider(height: 1),
          SizedBox(height: context.dimens.spaceSmPlus4),
          ValueListenableBuilder<bool>(
            valueListenable: viewModel.isMutedListenable,
            builder: (context, isMuted, _) {
              return _MuteAudioRow(
                isMuted: isMuted,
                onChanged: viewModel.setMuted,
              );
            },
          ),
          SizedBox(height: context.dimens.spaceSmPlus4),
          const Divider(height: 1),
          SizedBox(height: context.dimens.spaceSmPlus4),
          ValueListenableBuilder<bool>(
            valueListenable: viewModel.isMutedListenable,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReactiveVolumeSliderRow(
                  sliderKey: const Key('sound_strong_volume_slider'),
                  valueKey: const Key('sound_strong_volume_value'),
                  label: l10n.strongBeatVolumeLabel,
                  icon: Icons.looks_one_rounded,
                  volumeListenable: viewModel.strongVolumeListenable,
                  isMutedListenable: viewModel.isMutedListenable,
                  onChanged: viewModel.setStrongVolume,
                ),
                SizedBox(height: context.dimens.spaceSm),
                _ReactiveVolumeSliderRow(
                  sliderKey: const Key('sound_weak_volume_slider'),
                  valueKey: const Key('sound_weak_volume_value'),
                  label: l10n.weakBeatsVolumeLabel,
                  icon: Icons.music_note_outlined,
                  volumeListenable: viewModel.weakVolumeListenable,
                  isMutedListenable: viewModel.isMutedListenable,
                  onChanged: viewModel.setWeakVolume,
                ),
                SizedBox(height: context.dimens.spaceSm),
                _ReactiveVolumeSliderRow(
                  sliderKey: const Key('sound_subdivision_volume_slider'),
                  valueKey: const Key('sound_subdivision_volume_value'),
                  label: l10n.subdivisionsVolumeLabel,
                  icon: Icons.grain_rounded,
                  volumeListenable: viewModel.subdivisionVolumeListenable,
                  isMutedListenable: viewModel.isMutedListenable,
                  onChanged: viewModel.setSubdivisionVolume,
                ),
              ],
            ),
            builder: (context, isMuted, child) {
              return AnimatedOpacity(
                opacity: isMuted ? 0.45 : 1.0,
                duration: M3EMotion.short2,
                child: child,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReactiveVolumeSliderRow extends StatelessWidget {
  const _ReactiveVolumeSliderRow({
    required this.sliderKey,
    required this.valueKey,
    required this.label,
    required this.icon,
    required this.volumeListenable,
    required this.isMutedListenable,
    required this.onChanged,
  });

  final Key sliderKey;
  final Key valueKey;
  final String label;
  final IconData icon;
  final ValueListenable<int> volumeListenable;
  final ValueListenable<bool> isMutedListenable;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isMutedListenable,
      builder: (context, isMuted, _) {
        return ValueListenableBuilder<int>(
          valueListenable: volumeListenable,
          builder: (context, value, _) {
            return _VolumeSliderRow(
              sliderKey: sliderKey,
              valueKey: valueKey,
              label: label,
              icon: icon,
              value: value,
              enabled: !isMuted,
              onChanged: onChanged,
            );
          },
        );
      },
    );
  }
}

class _SoundTimbreGrid extends StatelessWidget {
  const _SoundTimbreGrid({
    required this.selectedSound,
    required this.onSelected,
  });

  final MetronomeSound selectedSound;
  final ValueChanged<MetronomeSound> onSelected;

  @override
  Widget build(BuildContext context) {
    final sounds = MetronomeSound.values;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SoundTimbreTile(
                sound: sounds[0],
                isSelected: selectedSound == sounds[0],
                onTap: () => onSelected(sounds[0]),
              ),
            ),
            SizedBox(width: context.dimens.spaceSm),
            Expanded(
              child: _SoundTimbreTile(
                sound: sounds[1],
                isSelected: selectedSound == sounds[1],
                onTap: () => onSelected(sounds[1]),
              ),
            ),
          ],
        ),
        SizedBox(height: context.dimens.spaceSm),
        Row(
          children: [
            Expanded(
              child: _SoundTimbreTile(
                sound: sounds[2],
                isSelected: selectedSound == sounds[2],
                onTap: () => onSelected(sounds[2]),
              ),
            ),
            SizedBox(width: context.dimens.spaceSm),
            Expanded(
              child: _SoundTimbreTile(
                sound: sounds[3],
                isSelected: selectedSound == sounds[3],
                onTap: () => onSelected(sounds[3]),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SoundTimbreTile extends StatelessWidget {
  const _SoundTimbreTile({
    required this.sound,
    required this.isSelected,
    required this.onTap,
  });

  final MetronomeSound sound;
  final bool isSelected;
  final VoidCallback onTap;

  IconData _iconFor(MetronomeSound sound) {
    return switch (sound) {
      MetronomeSound.click => Icons.adjust_rounded,
      MetronomeSound.woodBlock => Icons.music_note_rounded,
      MetronomeSound.beep => Icons.graphic_eq_rounded,
      MetronomeSound.drums => Icons.album_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final soundLabel = sound.localizedLabel(l10n);
    final soundDescription = sound.localizedDescription(l10n);
    final foreground = isSelected
        ? context.colorScheme.onSecondaryContainer
        : context.colorScheme.onSurface;
    final subtleForeground = isSelected
        ? context.colorScheme.onSecondaryContainer.withValues(alpha: 0.78)
        : context.colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$soundLabel, $soundDescription',
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: context.dimens.minTouchTarget),
        child: M3ECard(
          key: Key('sound_option_${sound.id}'),
          variant: isSelected ? M3ECardVariant.filled : M3ECardVariant.outlined,
          color: isSelected ? context.colorScheme.secondaryContainer : null,
          padding: EdgeInsets.symmetric(
            horizontal: context.dimens.spaceSmPlus4,
            vertical: context.dimens.spaceSmPlus2,
          ),
          onPressed: onTap,
          child: Row(
            children: [
              Icon(_iconFor(sound), size: 20, color: foreground),
              SizedBox(width: context.dimens.spaceSm),
              Expanded(
                child: Text(
                  soundLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (isSelected) ...[
                SizedBox(width: context.dimens.spaceXs),
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: context.colorScheme.primary,
                ),
              ] else ...[
                SizedBox(width: context.dimens.spaceXs),
                Icon(
                  Icons.circle_outlined,
                  size: 18,
                  color: subtleForeground.withValues(alpha: 0.45),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MuteAudioRow extends StatelessWidget {
  const _MuteAudioRow({required this.isMuted, required this.onChanged});

  final bool isMuted;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Icon(
          isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          size: 20,
          color: isMuted
              ? context.colorScheme.error
              : context.colorScheme.primary,
        ),
        SizedBox(width: context.dimens.spaceSmPlus4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.muteAudioTitle,
                style: context.textTheme.titleSmall?.copyWith(
                  color: context.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                l10n.muteAudioSubtitle,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: context.dimens.spaceSm),
        M3ESwitch(
          key: const Key('sound_mute_switch'),
          value: isMuted,
          onChanged: onChanged,
          semanticLabel: l10n.muteAudioTitle,
        ),
      ],
    );
  }
}

class _VolumeSliderRow extends StatelessWidget {
  const _VolumeSliderRow({
    required this.sliderKey,
    required this.valueKey,
    required this.label,
    required this.icon,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final Key sliderKey;
  final Key valueKey;
  final String label;
  final IconData icon;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: context.colorScheme.onSurfaceVariant),
            SizedBox(width: context.dimens.spaceSm),
            Expanded(
              child: Text(
                label,
                style: context.textTheme.labelLarge?.copyWith(
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              '$value%',
              key: valueKey,
              style: context.textTheme.labelMedium?.copyWith(
                color: context.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Semantics(
          label: context.l10n.volumeSliderSemantics(label),
          value: '$value%',
          child: M3ESlider(
            key: sliderKey,
            value: value.toDouble(),
            min: SoundSettings.minVolume.toDouble(),
            max: SoundSettings.maxVolume.toDouble(),
            size: M3ESliderSize.xs,
            enabled: enabled,
            label: '$value%',
            onChanged: (next) => onChanged(next.round()),
          ),
        ),
      ],
    );
  }
}

class _PlaybackSectionCard extends StatelessWidget {
  const _PlaybackSectionCard({
    required this.viewModel,
    required this.showBackgroundPlaybackOption,
  });

  final PreferencesViewModel viewModel;
  final bool showBackgroundPlaybackOption;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ValueListenableBuilder<PlaybackPreferencesState>(
      valueListenable: viewModel.playbackStateListenable,
      builder: (context, playback, _) {
        final keepScreenAwake = playback.isKeepScreenAwakeEnabled;
        final backgroundEnabled = playback.isBackgroundPlaybackEnabled;

        return M3ECard(
          key: const Key('playback_section_card'),
          variant: M3ECardVariant.elevated,
          padding: EdgeInsets.all(context.dimens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PlaybackToggleRow(
                switchKey: const Key('keep_screen_awake_switch'),
                icon: keepScreenAwake
                    ? Icons.stay_primary_portrait_rounded
                    : Icons.screen_lock_portrait_outlined,
                title: l10n.keepScreenAwakeTitle,
                subtitle: l10n.keepScreenAwakeSubtitle,
                value: keepScreenAwake,
                onChanged: viewModel.setKeepScreenAwake,
              ),
              if (showBackgroundPlaybackOption) ...[
                SizedBox(height: context.dimens.spaceSmPlus4),
                const Divider(height: 1),
                SizedBox(height: context.dimens.spaceSmPlus4),
                _PlaybackToggleRow(
                  switchKey: const Key('background_playback_switch'),
                  icon: backgroundEnabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  title: l10n.backgroundPlaybackTitle,
                  subtitle: l10n.backgroundPlaybackSubtitle,
                  value: backgroundEnabled,
                  onChanged: viewModel.setBackgroundPlaybackEnabled,
                ),
                if (backgroundEnabled &&
                    playback.notificationPermissionStatus !=
                        NotificationPermissionStatus.granted) ...[
                  SizedBox(height: context.dimens.spaceSmPlus4),
                  _NotificationPermissionBanner(
                    status: playback.notificationPermissionStatus,
                    onPressed: viewModel.requestOrOpenNotificationPermission,
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PlaybackToggleRow extends StatelessWidget {
  const _PlaybackToggleRow({
    required this.switchKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key switchKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: value
              ? context.colorScheme.primary
              : context.colorScheme.onSurfaceVariant,
        ),
        SizedBox(width: context.dimens.spaceSmPlus4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.textTheme.titleSmall?.copyWith(
                  color: context.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: context.dimens.spaceSm),
        M3ESwitch(
          key: switchKey,
          value: value,
          onChanged: onChanged,
          semanticLabel: title,
        ),
      ],
    );
  }
}

class _NotificationPermissionBanner extends StatelessWidget {
  const _NotificationPermissionBanner({
    required this.status,
    required this.onPressed,
  });

  final NotificationPermissionStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPermanentlyDenied =
        status == NotificationPermissionStatus.permanentlyDenied;

    return Container(
      key: const Key('notification_permission_banner'),
      padding: EdgeInsets.all(context.dimens.spaceSmPlus4),
      decoration: BoxDecoration(
        color: context.colorScheme.secondaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            isPermanentlyDenied
                ? Icons.settings_outlined
                : Icons.notifications_none_rounded,
            size: 20,
            color: context.colorScheme.onSecondaryContainer,
          ),
          SizedBox(width: context.dimens.spaceSmPlus4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.notificationPermissionPromptTitle,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: context.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  l10n.notificationPermissionPromptSubtitle,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSecondaryContainer.withValues(
                      alpha: 0.85,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.dimens.spaceSm),
          FilledButton.tonal(
            key: const Key('notification_permission_action_button'),
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.symmetric(
                horizontal: context.dimens.spaceSmPlus4,
                vertical: context.dimens.spaceXs,
              ),
            ),
            child: Text(
              isPermanentlyDenied
                  ? l10n.notificationPermissionSettingsButton
                  : l10n.notificationPermissionAllowButton,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSectionCard extends StatelessWidget {
  const _AboutSectionCard({required this.viewModel});

  final PreferencesViewModel viewModel;

  Future<void> _openUrl(BuildContext context, Uri uri) async {
    final launched = await viewModel.openUrl(uri);
    if (!launched && context.mounted) {
      showAppSnackbar(context, message: context.l10n.aboutOpenLinkError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return M3ECard(
      key: const Key('about_section_card'),
      variant: M3ECardVariant.elevated,
      padding: EdgeInsets.all(context.dimens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(
                    context.dimens.radiusDefault,
                  ),
                ),
                alignment: Alignment.center,
                child: const MetronomeLogo(
                  key: Key('about_app_logo'),
                  size: 40,
                ),
              ),
              SizedBox(width: context.dimens.spaceSmPlus4),
              Expanded(
                child: Text(
                  l10n.appTitle,
                  style: context.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.dimens.spaceSmPlus4),
          const Divider(height: 1),
          SizedBox(height: context.dimens.spaceSmPlus4),
          _AboutInfoRow(
            rowKey: const Key('about_version_row'),
            icon: Icons.tag_rounded,
            title: l10n.aboutAppVersionTitle,
            trailing: ValueListenableBuilder<AppVersionInfo?>(
              valueListenable: viewModel.appVersionListenable,
              builder: (context, info, _) {
                return Text(
                  info?.formatted ?? '—',
                  key: const Key('about_version_value'),
                  style: context.textTheme.labelLarge?.copyWith(
                    color: context.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                );
              },
            ),
          ),
          SizedBox(height: context.dimens.spaceSmPlus4),
          const Divider(height: 1),
          SizedBox(height: context.dimens.spaceSmPlus4),
          _AboutInfoRow(
            rowKey: const Key('about_source_code_row'),
            icon: Icons.code_rounded,
            title: l10n.aboutSourceCodeTitle,
            subtitle: l10n.aboutSourceCodeSubtitle,
            trailing: Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: context.colorScheme.onSurfaceVariant,
            ),
            onTap: () => _openUrl(context, PreferencesViewModel.sourceCodeUri),
          ),
          SizedBox(height: context.dimens.spaceSmPlus4),
          const Divider(height: 1),
          SizedBox(height: context.dimens.spaceSmPlus4),
          _AboutInfoRow(
            rowKey: const Key('about_developer_row'),
            icon: Icons.person_outline_rounded,
            title: l10n.aboutDeveloperTitle,
            subtitle: l10n.aboutDeveloperSubtitle,
            trailing: Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: context.colorScheme.onSurfaceVariant,
            ),
            onTap: () =>
                _openUrl(context, PreferencesViewModel.developerProfileUri),
          ),
          SizedBox(height: context.dimens.spaceSmPlus4),
          const Divider(height: 1),
          SizedBox(height: context.dimens.spaceSmPlus4),
          _AboutInfoRow(
            rowKey: const Key('about_privacy_policy_row'),
            icon: Icons.privacy_tip_outlined,
            title: l10n.aboutPrivacyPolicyTitle,
            trailing: Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: context.colorScheme.onSurfaceVariant,
            ),
            onTap: () =>
                _openUrl(context, PreferencesViewModel.privacyPolicyUri),
          ),
        ],
      ),
    );
  }
}

class _AboutInfoRow extends StatelessWidget {
  const _AboutInfoRow({
    required this.rowKey,
    required this.icon,
    required this.title,
    required this.trailing,
    this.subtitle,
    this.onTap,
  });

  final Key rowKey;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        Icon(icon, size: 20, color: context.colorScheme.onSurfaceVariant),
        SizedBox(width: context.dimens.spaceSmPlus4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.textTheme.titleSmall?.copyWith(
                  color: context.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(width: context.dimens.spaceSm),
        trailing,
      ],
    );

    if (onTap == null) {
      return KeyedSubtree(key: rowKey, child: content);
    }

    return Semantics(
      button: true,
      label: subtitle == null ? title : '$title, $subtitle',
      child: InkWell(
        key: rowKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.dimens.radiusSm),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.dimens.spaceXs),
          child: content,
        ),
      ),
    );
  }
}
