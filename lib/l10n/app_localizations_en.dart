// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Metronome';

  @override
  String get navMetronome => 'Metronome';

  @override
  String get navPresets => 'Presets';

  @override
  String get navSetlists => 'Setlists';

  @override
  String get navSettings => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get create => 'Create';

  @override
  String get delete => 'Delete';

  @override
  String get activeBadge => 'Active';

  @override
  String get bpmUnit => 'BPM';

  @override
  String get untitledPreset => 'Untitled Preset';

  @override
  String get untitledSetlist => 'Untitled Setlist';

  @override
  String presetCopyName(String originalName) {
    return '$originalName (Copy)';
  }

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get soundClickLabel => 'Click';

  @override
  String get soundClickDescription => 'Crisp studio precision click';

  @override
  String get soundWoodBlockLabel => 'Wood Block';

  @override
  String get soundWoodBlockDescription => 'Warm resonant wooden block';

  @override
  String get soundBeepLabel => 'Beep';

  @override
  String get soundBeepDescription => 'Clear digital metronome tone';

  @override
  String get soundDrumsLabel => 'Drums';

  @override
  String get soundDrumsDescription => 'Acoustic kick, rim & hi-hat';

  @override
  String get subdivisionQuarter => 'Quarter';

  @override
  String get subdivisionEighths => 'Eighths';

  @override
  String get subdivisionTriplets => 'Triplets';

  @override
  String get subdivisionSixteenths => 'Sixteenths';

  @override
  String pulsesPerBeat(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pulses per beat',
      one: '1 pulse per beat',
    );
    return '$_temp0';
  }

  @override
  String subdivisionOptionSemantics(String label, int count) {
    return 'Subdivision $label ($count per beat)';
  }

  @override
  String get beatAccentStrong => 'Strong';

  @override
  String get beatAccentMedium => 'Medium';

  @override
  String get beatAccentWeak => 'Weak';

  @override
  String get beatAccentSubdivision => 'Subdivision';

  @override
  String get metronomeHeader => 'Metronome';

  @override
  String get savePresetAction => 'Save Preset';

  @override
  String savedPresetSnackbar(String name) {
    return 'Saved preset \"$name\"';
  }

  @override
  String beatIndicatorPlayingSemantics(int beat, int total) {
    return 'Beat $beat of $total';
  }

  @override
  String beatIndicatorStoppedSemantics(int beatCount) {
    String _temp0 = intl.Intl.pluralLogic(
      beatCount,
      locale: localeName,
      other: '$beatCount beats',
      one: '1 beat',
    );
    return 'Pulse indicator stopped, $_temp0 per bar';
  }

  @override
  String get decreaseBpmSemantics => 'Decrease BPM by 1';

  @override
  String get increaseBpmSemantics => 'Increase BPM by 1';

  @override
  String bpmValueSemantics(int bpm, String tempoMarking) {
    return '$bpm beats per minute, $tempoMarking';
  }

  @override
  String get bpmSliderSemantics => 'BPM quick adjust slider';

  @override
  String bpmWithUnit(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get tapTempoSemantics => 'Tap tempo';

  @override
  String get tapTempoLabel => 'Tap tempo';

  @override
  String get stopMetronomeSemantics => 'Stop metronome';

  @override
  String get startMetronomeSemantics => 'Start metronome';

  @override
  String get timeSignatureCaption => 'Time sig';

  @override
  String timeSignatureSelectorSemantics(String label) {
    return 'Time signature $label. Tap to change.';
  }

  @override
  String get subdivisionCaption => 'Subdivision';

  @override
  String subdivisionSelectorSemantics(String label) {
    return 'Subdivision $label. Tap to change.';
  }

  @override
  String get downbeatAccentOnTooltip => 'Downbeat accent on';

  @override
  String get downbeatAccentOffTooltip => 'Downbeat accent off';

  @override
  String get downbeatAccentOnSemantics => 'Accent on Beat 1 enabled';

  @override
  String get downbeatAccentOffSemantics => 'Accent on Beat 1 disabled';

  @override
  String get timeSignatureSheetTitle => 'Time signature';

  @override
  String get timeSignaturePresetsSection => 'Presets';

  @override
  String timeSignatureOptionSemantics(String label) {
    return 'Time signature $label';
  }

  @override
  String get customMeterSection => 'Custom meter';

  @override
  String get beatsPerBarLabel => 'Beats per bar';

  @override
  String get numeratorRangeLabel => 'Numerator (1–16)';

  @override
  String get decreaseBeatsPerBarSemantics => 'Decrease beats per bar';

  @override
  String get increaseBeatsPerBarSemantics => 'Increase beats per bar';

  @override
  String get noteValueDenominatorLabel => 'Note value (denominator)';

  @override
  String denominatorSemantics(int denom) {
    return 'Denominator $denom';
  }

  @override
  String get subdivisionsSheetTitle => 'Subdivisions';

  @override
  String get nextBarBadge => 'Next bar';

  @override
  String get exitSetlistTooltip => 'Exit setlist';

  @override
  String get previousSongSemantics => 'Previous song in setlist';

  @override
  String get nextSongSemantics => 'Next song in setlist';

  @override
  String setlistPosition(int current, int total) {
    return '$current of $total';
  }

  @override
  String get preferencesHeader => 'Preferences';

  @override
  String get backToMetronomeTooltip => 'Back to metronome';

  @override
  String get appearanceSectionHeader => 'Appearance';

  @override
  String get appearanceDescription =>
      'Choose between dark mode, light mode, or match your device system appearance.';

  @override
  String get physicalMetronomeStyleTitle => 'Physical metronome style';

  @override
  String get bpmSliderPositionTitle => 'BPM slider position';

  @override
  String get bpmSliderPositionSubtitle =>
      'Place the vertical tempo slider on the left or right side for left- or right-handed comfort.';

  @override
  String get bpmSliderPositionLeft => 'Left';

  @override
  String get bpmSliderPositionRight => 'Right';

  @override
  String get languageSectionHeader => 'Language';

  @override
  String get languageDescription =>
      'Choose the app language or follow your device system language.';

  @override
  String get soundsSectionHeader => 'Sounds & volumes';

  @override
  String get soundsDescription =>
      'Select the click timbre, balance strong, weak, and subdivision volumes, or mute audio while keeping the visual pulse.';

  @override
  String get muteAudioTitle => 'Mute audio';

  @override
  String get muteAudioSubtitle =>
      'Silence click while keeping visual beat indicator active';

  @override
  String get strongBeatVolumeLabel => 'Strong Beat';

  @override
  String get weakBeatsVolumeLabel => 'Weak Beats';

  @override
  String get subdivisionsVolumeLabel => 'Subdivisions';

  @override
  String volumeSliderSemantics(String label) {
    return '$label volume';
  }

  @override
  String get playbackSectionHeader => 'Playback';

  @override
  String get keepScreenAwakeTitle => 'Keep screen awake';

  @override
  String get keepScreenAwakeSubtitle =>
      'Prevent the screen from turning off automatically while the metronome is playing.';

  @override
  String get backgroundPlaybackSectionHeader => 'Background playback';

  @override
  String get backgroundPlaybackTitle => 'Play in background';

  @override
  String get backgroundPlaybackSubtitle =>
      'Keep the metronome running with media notification and lock screen controls when you leave the app.';

  @override
  String get notificationPermissionPromptTitle =>
      'Notification controls disabled';

  @override
  String get notificationPermissionPromptSubtitle =>
      'Allow notifications to show playback controls on the status bar and lock screen.';

  @override
  String get notificationPermissionAllowButton => 'Allow';

  @override
  String get notificationPermissionSettingsButton => 'Open settings';

  @override
  String get presetsHeader => 'Presets';

  @override
  String get newPresetButton => 'New Preset';

  @override
  String get searchPresetsPlaceholder => 'Search';

  @override
  String get clearSearchTooltip => 'Clear search';

  @override
  String presetCardSemantics(String name, int bpm, String timeSignature) {
    return '$name, $bpm BPM, $timeSignature';
  }

  @override
  String unfavoritePresetTooltip(String name) {
    return 'Unfavorite $name';
  }

  @override
  String favoritePresetTooltip(String name) {
    return 'Favorite $name';
  }

  @override
  String presetBpmTempoSummary(int bpm, String tempoMarking) {
    return '$bpm BPM · $tempoMarking';
  }

  @override
  String get accentOnBadge => 'Accent on';

  @override
  String get accentOffBadge => 'Accent off';

  @override
  String editPresetTooltip(String name) {
    return 'Edit $name';
  }

  @override
  String duplicatePresetTooltip(String name) {
    return 'Duplicate $name';
  }

  @override
  String deletePresetTooltip(String name) {
    return 'Delete $name';
  }

  @override
  String noPresetsMatchQuery(String query) {
    return 'No presets match \"$query\"';
  }

  @override
  String get noPresetsSavedTitle => 'No presets saved yet';

  @override
  String get noPresetsMatchSubtitle =>
      'Try another keyword or clear your search filter.';

  @override
  String get noPresetsSavedSubtitle =>
      'Save tempo, time signature, subdivision, and rehearsal notes for one-tap recall.';

  @override
  String get clearSearchButton => 'Clear Search';

  @override
  String get createPresetButton => 'Create Preset';

  @override
  String get deletePresetDialogTitle => 'Delete Preset?';

  @override
  String deletePresetDialogMessage(String name) {
    return 'Are you sure you want to delete \"$name\"? This action cannot be undone.';
  }

  @override
  String deletePresetSetlistWarning(int count, String setlistNames) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Warning: Used in $count setlists: $setlistNames. Deleting this preset will remove it from those setlists.',
      one:
          'Warning: Used in 1 setlist: $setlistNames. Deleting this preset will remove it from those setlists.',
    );
    return '$_temp0';
  }

  @override
  String get presetNameRequiredError => 'Enter a preset name to save.';

  @override
  String get editPresetSheetTitle => 'Edit preset';

  @override
  String get newPresetSheetTitle => 'New preset';

  @override
  String get removeFromFavoritesTooltip => 'Remove from favorites';

  @override
  String get markAsFavoriteTooltip => 'Mark as favorite';

  @override
  String get presetNameLabel => 'Preset name';

  @override
  String get presetNameOptionalLabel => 'Preset name (optional)';

  @override
  String presetAutoNameFormat(int bpm, String timeSignature) {
    return '$bpm BPM · $timeSignature';
  }

  @override
  String get closeSheetTooltip => 'Close';

  @override
  String get presetSettingsSummaryLabel => 'Metronome settings';

  @override
  String get customizeParametersButton => 'Customize settings';

  @override
  String get hideParametersButton => 'Hide options';

  @override
  String get presetNamePlaceholder => 'e.g. Opening Groove';

  @override
  String get presetNoteLabel => 'Note (optional)';

  @override
  String get presetNotePlaceholder => 'e.g. Count-in at the start';

  @override
  String get tempoSectionLabel => 'Tempo';

  @override
  String get decreasePresetBpmSemantics => 'Decrease preset BPM';

  @override
  String get increasePresetBpmSemantics => 'Increase preset BPM';

  @override
  String beatsCountLabel(int count) {
    return 'Beats: $count';
  }

  @override
  String get accentOnBeat1Label => 'Accent on beat 1';

  @override
  String get saveChangesButton => 'Save Changes';

  @override
  String get savePresetButton => 'Save Preset';

  @override
  String get setlistsHeader => 'Setlists';

  @override
  String get newSetlistButton => 'New Setlist';

  @override
  String get newSetlistDialogTitle => 'New Setlist';

  @override
  String get renameSetlistDialogTitle => 'Rename Setlist';

  @override
  String get deleteSetlistDialogTitle => 'Delete Setlist?';

  @override
  String deleteSetlistDialogMessage(String name) {
    return 'Are you sure you want to delete \"$name\"? Your saved presets will remain in your library.';
  }

  @override
  String get emptySetlistPreview => 'Empty setlist — tap to add presets';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: '0 songs',
    );
    return '$_temp0';
  }

  @override
  String setlistCardSemantics(String name, String songCountLabel) {
    return '$name, $songCountLabel';
  }

  @override
  String setlistCardSubtitle(String songCountLabel, String previewText) {
    return '$songCountLabel · $previewText';
  }

  @override
  String get activateSetlistButton => 'Activate';

  @override
  String renameSetlistTooltip(String name) {
    return 'Rename $name';
  }

  @override
  String deleteSetlistTooltip(String name) {
    return 'Delete $name';
  }

  @override
  String get noSetlistsTitle => 'No setlists yet';

  @override
  String get noSetlistsSubtitle =>
      'Group your saved presets into ordered gig or rehearsal setlists with seamless bar-synced transitions.';

  @override
  String get createSetlistButton => 'Create Setlist';

  @override
  String get setlistNameRequiredError => 'Enter a setlist name.';

  @override
  String get setlistNameLabel => 'Setlist name';

  @override
  String get setlistNamePlaceholder => 'e.g. Friday Gig';

  @override
  String setlistSongCountAndReorderHint(String songCountLabel) {
    return '$songCountLabel · Drag to reorder';
  }

  @override
  String get renameSetlistGenericTooltip => 'Rename setlist';

  @override
  String get addPresetButton => 'Add Preset';

  @override
  String get emptySetlistDetailTitle => 'This setlist has no songs yet.';

  @override
  String get emptySetlistDetailSubtitle =>
      'Tap \"Add Preset\" above to build your song order.';

  @override
  String removePresetTooltip(String name) {
    return 'Remove $name';
  }

  @override
  String get addPresetPickerTitle => 'Add preset to setlist';

  @override
  String get addPresetPickerEmpty =>
      'No presets saved yet. Create a preset in the Presets tab first.';

  @override
  String get undoAction => 'Undo';

  @override
  String get goToMetronomeAction => 'Metronome';

  @override
  String moreActionsTooltip(String name) {
    return 'More actions for $name';
  }

  @override
  String get editAction => 'Edit';

  @override
  String get renameAction => 'Rename';

  @override
  String get duplicateAction => 'Duplicate';

  @override
  String get removeAction => 'Remove';

  @override
  String get favoriteAction => 'Favorite';

  @override
  String get unfavoriteAction => 'Unfavorite';

  @override
  String get addToSetlistAction => 'Add to setlist';

  @override
  String get openSetlistAction => 'Open songs';

  @override
  String get playFromHereAction => 'Play from here';

  @override
  String get removeFromSetlistAction => 'Remove from setlist';

  @override
  String filterAllLabel(int count) {
    return 'All ($count)';
  }

  @override
  String filterFavoritesLabel(int count) {
    return 'Favorites ($count)';
  }

  @override
  String get noFavoritePresetsTitle => 'No favorite presets yet';

  @override
  String get noFavoritePresetsSubtitle =>
      'Tap the star or swipe right on any preset to pin your favorites here.';

  @override
  String get showAllPresetsButton => 'Show All Presets';

  @override
  String presetLoadedSnackbar(String name) {
    return 'Loaded \"$name\"';
  }

  @override
  String presetDuplicatedSnackbar(String name) {
    return 'Duplicated \"$name\"';
  }

  @override
  String presetDeletedSnackbar(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String presetDeletedWithSetlistsSnackbar(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted \"$name\" (removed from $count setlists)',
      one: 'Deleted \"$name\" (removed from 1 setlist)',
    );
    return '$_temp0';
  }

  @override
  String presetAddedToSetlistSnackbar(String presetName, String setlistName) {
    return 'Added \"$presetName\" to \"$setlistName\"';
  }

  @override
  String selectSetlistForPresetTitle(String name) {
    return 'Add \"$name\" to setlist';
  }

  @override
  String get createNewSetlistOption => 'Create new setlist';

  @override
  String setlistCopyName(String originalName) {
    return '$originalName (Copy)';
  }

  @override
  String setlistActivatedSnackbar(String name) {
    return 'Activated \"$name\"';
  }

  @override
  String setlistDuplicatedSnackbar(String name) {
    return 'Duplicated \"$name\"';
  }

  @override
  String setlistDeletedSnackbar(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String songRemovedFromSetlistSnackbar(String name) {
    return 'Removed \"$name\" from setlist';
  }

  @override
  String songsAddedToSetlistSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count songs to setlist',
      one: 'Added 1 song to setlist',
    );
    return '$_temp0';
  }

  @override
  String addSelectedPresetsButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count songs',
      one: 'Add 1 song',
      zero: 'Add selected',
    );
    return '$_temp0';
  }

  @override
  String get searchPresetsInPickerPlaceholder => 'Search';

  @override
  String get activateSetlistActiveButton => 'Active · Restart';

  @override
  String get setlistEmptyActionHint => 'Add songs to activate';

  @override
  String get aboutSectionHeader => 'About';

  @override
  String get aboutAppVersionTitle => 'App version';

  @override
  String get aboutSourceCodeTitle => 'Source code';

  @override
  String get aboutSourceCodeSubtitle => 'View on GitHub';

  @override
  String get aboutDeveloperTitle => 'Developed by Mateus Navarro';

  @override
  String get aboutDeveloperSubtitle => 'GitHub profile';

  @override
  String get aboutPrivacyPolicyTitle => 'Privacy policy';

  @override
  String get aboutOpenLinkError => 'Could not open link';
}
