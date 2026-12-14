import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get appTitle;

  /// Navigation label for the Metronome screen
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get navMetronome;

  /// Navigation label for the Presets screen
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get navPresets;

  /// Navigation label for the Setlists screen
  ///
  /// In en, this message translates to:
  /// **'Setlists'**
  String get navSetlists;

  /// Navigation label for the Settings screen
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// Generic cancel button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Generic save button label
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Generic create button label
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// Generic delete button label
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Badge indicating the currently active preset or setlist
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeBadge;

  /// Beats per minute unit label
  ///
  /// In en, this message translates to:
  /// **'BPM'**
  String get bpmUnit;

  /// Fallback display name when a preset has no name
  ///
  /// In en, this message translates to:
  /// **'Untitled Preset'**
  String get untitledPreset;

  /// Fallback display name when a setlist has no name
  ///
  /// In en, this message translates to:
  /// **'Untitled Setlist'**
  String get untitledSetlist;

  /// Name template when duplicating a preset
  ///
  /// In en, this message translates to:
  /// **'{originalName} (Copy)'**
  String presetCopyName(String originalName);

  /// Theme option matching the device system theme
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// Light theme option
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// Dark theme option
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// Language option matching the device system locale
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Portuguese language option
  ///
  /// In en, this message translates to:
  /// **'Português'**
  String get languagePortuguese;

  /// Display label for the Click sound timbre
  ///
  /// In en, this message translates to:
  /// **'Click'**
  String get soundClickLabel;

  /// Accessible description for the Click sound timbre
  ///
  /// In en, this message translates to:
  /// **'Crisp studio precision click'**
  String get soundClickDescription;

  /// Display label for the Wood Block sound timbre
  ///
  /// In en, this message translates to:
  /// **'Wood Block'**
  String get soundWoodBlockLabel;

  /// Accessible description for the Wood Block sound timbre
  ///
  /// In en, this message translates to:
  /// **'Warm resonant wooden block'**
  String get soundWoodBlockDescription;

  /// Display label for the Beep sound timbre
  ///
  /// In en, this message translates to:
  /// **'Beep'**
  String get soundBeepLabel;

  /// Accessible description for the Beep sound timbre
  ///
  /// In en, this message translates to:
  /// **'Clear digital metronome tone'**
  String get soundBeepDescription;

  /// Display label for the Drums sound timbre
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get soundDrumsLabel;

  /// Accessible description for the Drums sound timbre
  ///
  /// In en, this message translates to:
  /// **'Acoustic kick, rim & hi-hat'**
  String get soundDrumsDescription;

  /// Display label for quarter-note (1 pulse per beat) subdivision
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get subdivisionQuarter;

  /// Display label for eighth-note (2 pulses per beat) subdivision
  ///
  /// In en, this message translates to:
  /// **'Eighths'**
  String get subdivisionEighths;

  /// Display label for triplet (3 pulses per beat) subdivision
  ///
  /// In en, this message translates to:
  /// **'Triplets'**
  String get subdivisionTriplets;

  /// Display label for sixteenth-note (4 pulses per beat) subdivision
  ///
  /// In en, this message translates to:
  /// **'Sixteenths'**
  String get subdivisionSixteenths;

  /// Subtitle showing how many pulses occur per beat
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pulse per beat} other{{count} pulses per beat}}'**
  String pulsesPerBeat(int count);

  /// Accessibility label for a subdivision option
  ///
  /// In en, this message translates to:
  /// **'Subdivision {label} ({count} per beat)'**
  String subdivisionOptionSemantics(String label, int count);

  /// Display label for strong beat accent
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get beatAccentStrong;

  /// Display label for medium beat accent
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get beatAccentMedium;

  /// Display label for weak beat accent
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get beatAccentWeak;

  /// Display label for subdivision click accent
  ///
  /// In en, this message translates to:
  /// **'Subdivision'**
  String get beatAccentSubdivision;

  /// Header title on the main metronome screen
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get metronomeHeader;

  /// Header button label to save current metronome settings as a preset
  ///
  /// In en, this message translates to:
  /// **'Save Preset'**
  String get savePresetAction;

  /// Snackbar confirmation after saving a preset
  ///
  /// In en, this message translates to:
  /// **'Saved preset \"{name}\"'**
  String savedPresetSnackbar(String name);

  /// Accessibility label for active beat indicator while playing
  ///
  /// In en, this message translates to:
  /// **'Beat {beat} of {total}'**
  String beatIndicatorPlayingSemantics(int beat, int total);

  /// Accessibility label for beat indicator when stopped
  ///
  /// In en, this message translates to:
  /// **'Pulse indicator stopped, {beatCount, plural, =1{1 beat} other{{beatCount} beats}} per bar'**
  String beatIndicatorStoppedSemantics(int beatCount);

  /// Tooltip and accessibility label for BPM decrement button
  ///
  /// In en, this message translates to:
  /// **'Decrease BPM by 1'**
  String get decreaseBpmSemantics;

  /// Tooltip and accessibility label for BPM increment button
  ///
  /// In en, this message translates to:
  /// **'Increase BPM by 1'**
  String get increaseBpmSemantics;

  /// Accessibility label for hero BPM display
  ///
  /// In en, this message translates to:
  /// **'{bpm} beats per minute, {tempoMarking}'**
  String bpmValueSemantics(int bpm, String tempoMarking);

  /// Accessibility label for BPM slider
  ///
  /// In en, this message translates to:
  /// **'BPM quick adjust slider'**
  String get bpmSliderSemantics;

  /// BPM numeric value with unit
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String bpmWithUnit(int bpm);

  /// Accessibility label for Tap Tempo button
  ///
  /// In en, this message translates to:
  /// **'Tap tempo'**
  String get tapTempoSemantics;

  /// Visible label on Tap Tempo button
  ///
  /// In en, this message translates to:
  /// **'Tap tempo'**
  String get tapTempoLabel;

  /// Accessibility label for Play/Stop button while playing
  ///
  /// In en, this message translates to:
  /// **'Stop metronome'**
  String get stopMetronomeSemantics;

  /// Accessibility label for Play/Stop button while stopped
  ///
  /// In en, this message translates to:
  /// **'Start metronome'**
  String get startMetronomeSemantics;

  /// Compact caption for time signature selector card
  ///
  /// In en, this message translates to:
  /// **'Time sig'**
  String get timeSignatureCaption;

  /// Accessibility label for time signature selector card
  ///
  /// In en, this message translates to:
  /// **'Time signature {label}. Tap to change.'**
  String timeSignatureSelectorSemantics(String label);

  /// Compact caption for subdivision selector card
  ///
  /// In en, this message translates to:
  /// **'Subdivision'**
  String get subdivisionCaption;

  /// Accessibility label for subdivision selector card
  ///
  /// In en, this message translates to:
  /// **'Subdivision {label}. Tap to change.'**
  String subdivisionSelectorSemantics(String label);

  /// Tooltip for accent toggle when enabled
  ///
  /// In en, this message translates to:
  /// **'Downbeat accent on'**
  String get downbeatAccentOnTooltip;

  /// Tooltip for accent toggle when disabled
  ///
  /// In en, this message translates to:
  /// **'Downbeat accent off'**
  String get downbeatAccentOffTooltip;

  /// Accessibility label for accent toggle when enabled
  ///
  /// In en, this message translates to:
  /// **'Accent on Beat 1 enabled'**
  String get downbeatAccentOnSemantics;

  /// Accessibility label for accent toggle when disabled
  ///
  /// In en, this message translates to:
  /// **'Accent on Beat 1 disabled'**
  String get downbeatAccentOffSemantics;

  /// Title of the time signature bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Time signature'**
  String get timeSignatureSheetTitle;

  /// Section header for standard preset time signatures
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get timeSignaturePresetsSection;

  /// Accessibility label for a time signature preset pill
  ///
  /// In en, this message translates to:
  /// **'Time signature {label}'**
  String timeSignatureOptionSemantics(String label);

  /// Section header for custom numerator/denominator controls
  ///
  /// In en, this message translates to:
  /// **'Custom meter'**
  String get customMeterSection;

  /// Label for custom time signature numerator
  ///
  /// In en, this message translates to:
  /// **'Beats per bar'**
  String get beatsPerBarLabel;

  /// Helper label showing valid numerator range
  ///
  /// In en, this message translates to:
  /// **'Numerator (1–16)'**
  String get numeratorRangeLabel;

  /// Tooltip and accessibility label for decrementing beats per bar
  ///
  /// In en, this message translates to:
  /// **'Decrease beats per bar'**
  String get decreaseBeatsPerBarSemantics;

  /// Tooltip and accessibility label for incrementing beats per bar
  ///
  /// In en, this message translates to:
  /// **'Increase beats per bar'**
  String get increaseBeatsPerBarSemantics;

  /// Label for custom time signature denominator
  ///
  /// In en, this message translates to:
  /// **'Note value (denominator)'**
  String get noteValueDenominatorLabel;

  /// Accessibility label for denominator pill
  ///
  /// In en, this message translates to:
  /// **'Denominator {denom}'**
  String denominatorSemantics(int denom);

  /// Title of the subdivisions bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Subdivisions'**
  String get subdivisionsSheetTitle;

  /// Badge indicating a pending bar-synced setlist transition
  ///
  /// In en, this message translates to:
  /// **'Next bar'**
  String get nextBarBadge;

  /// Tooltip for closing the active setlist stepper bar
  ///
  /// In en, this message translates to:
  /// **'Exit setlist'**
  String get exitSetlistTooltip;

  /// Tooltip and accessibility label for stepping to previous song
  ///
  /// In en, this message translates to:
  /// **'Previous song in setlist'**
  String get previousSongSemantics;

  /// Tooltip and accessibility label for stepping to next song
  ///
  /// In en, this message translates to:
  /// **'Next song in setlist'**
  String get nextSongSemantics;

  /// Setlist song position indicator
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String setlistPosition(int current, int total);

  /// Header title on the Preferences screen
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesHeader;

  /// Tooltip for back button on Preferences screen
  ///
  /// In en, this message translates to:
  /// **'Back to metronome'**
  String get backToMetronomeTooltip;

  /// Section header for theme settings
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSectionHeader;

  /// Description text in the Appearance card
  ///
  /// In en, this message translates to:
  /// **'Choose between dark mode, light mode, or match your device system appearance.'**
  String get appearanceDescription;

  /// Toggle title switching between the classic horizontal BPM control and the physical vertical metronome slider
  ///
  /// In en, this message translates to:
  /// **'Physical metronome style'**
  String get physicalMetronomeStyleTitle;

  /// Title for the left/right vertical BPM slider handedness preference
  ///
  /// In en, this message translates to:
  /// **'BPM slider position'**
  String get bpmSliderPositionTitle;

  /// Subtitle explaining the left/right vertical BPM slider position preference
  ///
  /// In en, this message translates to:
  /// **'Place the vertical tempo slider on the left or right side for left- or right-handed comfort.'**
  String get bpmSliderPositionSubtitle;

  /// Option label placing the vertical BPM slider on the left side
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get bpmSliderPositionLeft;

  /// Option label placing the vertical BPM slider on the right side
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get bpmSliderPositionRight;

  /// Section header for language settings
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSectionHeader;

  /// Description text in the Language card
  ///
  /// In en, this message translates to:
  /// **'Choose the app language or follow your device system language.'**
  String get languageDescription;

  /// Section header for audio timbre and volume settings
  ///
  /// In en, this message translates to:
  /// **'Sounds & volumes'**
  String get soundsSectionHeader;

  /// Description text in the Sounds & Volumes card
  ///
  /// In en, this message translates to:
  /// **'Select the click timbre, balance strong, weak, and subdivision volumes, or mute audio while keeping the visual pulse.'**
  String get soundsDescription;

  /// Title for mute audio switch row
  ///
  /// In en, this message translates to:
  /// **'Mute audio'**
  String get muteAudioTitle;

  /// Subtitle for mute audio switch row
  ///
  /// In en, this message translates to:
  /// **'Silence click while keeping visual beat indicator active'**
  String get muteAudioSubtitle;

  /// Slider label for strong beat volume
  ///
  /// In en, this message translates to:
  /// **'Strong Beat'**
  String get strongBeatVolumeLabel;

  /// Slider label for weak beats volume
  ///
  /// In en, this message translates to:
  /// **'Weak Beats'**
  String get weakBeatsVolumeLabel;

  /// Slider label for subdivisions volume
  ///
  /// In en, this message translates to:
  /// **'Subdivisions'**
  String get subdivisionsVolumeLabel;

  /// Accessibility label for a volume slider
  ///
  /// In en, this message translates to:
  /// **'{label} volume'**
  String volumeSliderSemantics(String label);

  /// Section header for playback behavior settings
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playbackSectionHeader;

  /// Title for the keep screen awake switch
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake'**
  String get keepScreenAwakeTitle;

  /// Subtitle explaining keep screen awake while playing
  ///
  /// In en, this message translates to:
  /// **'Prevent the screen from turning off automatically while the metronome is playing.'**
  String get keepScreenAwakeSubtitle;

  /// Section header for background playback and notification settings
  ///
  /// In en, this message translates to:
  /// **'Background playback'**
  String get backgroundPlaybackSectionHeader;

  /// Title for the background playback switch
  ///
  /// In en, this message translates to:
  /// **'Play in background'**
  String get backgroundPlaybackTitle;

  /// Subtitle explaining background playback and media controls
  ///
  /// In en, this message translates to:
  /// **'Keep the metronome running with media notification and lock screen controls when you leave the app.'**
  String get backgroundPlaybackSubtitle;

  /// Title of the inline prompt when notification permission is not granted
  ///
  /// In en, this message translates to:
  /// **'Notification controls disabled'**
  String get notificationPermissionPromptTitle;

  /// Subtitle explaining why notification permission is helpful
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to show playback controls on the status bar and lock screen.'**
  String get notificationPermissionPromptSubtitle;

  /// Action button label to request notification permission
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get notificationPermissionAllowButton;

  /// Action button label to open system notification settings when permission is blocked
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get notificationPermissionSettingsButton;

  /// Header title on the Presets screen
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get presetsHeader;

  /// Primary button label to create a new preset
  ///
  /// In en, this message translates to:
  /// **'New Preset'**
  String get newPresetButton;

  /// Placeholder text in the presets search field
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchPresetsPlaceholder;

  /// Tooltip for clearing the preset search field
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchTooltip;

  /// Accessibility label for a preset card
  ///
  /// In en, this message translates to:
  /// **'{name}, {bpm} BPM, {timeSignature}'**
  String presetCardSemantics(String name, int bpm, String timeSignature);

  /// Tooltip to remove a preset from favorites
  ///
  /// In en, this message translates to:
  /// **'Unfavorite {name}'**
  String unfavoritePresetTooltip(String name);

  /// Tooltip to mark a preset as favorite
  ///
  /// In en, this message translates to:
  /// **'Favorite {name}'**
  String favoritePresetTooltip(String name);

  /// Badge text combining BPM and tempo marking
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM · {tempoMarking}'**
  String presetBpmTempoSummary(int bpm, String tempoMarking);

  /// Preset parameter badge when downbeat accent is enabled
  ///
  /// In en, this message translates to:
  /// **'Accent on'**
  String get accentOnBadge;

  /// Preset parameter badge when downbeat accent is disabled
  ///
  /// In en, this message translates to:
  /// **'Accent off'**
  String get accentOffBadge;

  /// Tooltip for editing a preset
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editPresetTooltip(String name);

  /// Tooltip for duplicating a preset
  ///
  /// In en, this message translates to:
  /// **'Duplicate {name}'**
  String duplicatePresetTooltip(String name);

  /// Tooltip for deleting a preset
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deletePresetTooltip(String name);

  /// Empty search state title
  ///
  /// In en, this message translates to:
  /// **'No presets match \"{query}\"'**
  String noPresetsMatchQuery(String query);

  /// Empty presets library title
  ///
  /// In en, this message translates to:
  /// **'No presets saved yet'**
  String get noPresetsSavedTitle;

  /// Empty search state subtitle
  ///
  /// In en, this message translates to:
  /// **'Try another keyword or clear your search filter.'**
  String get noPresetsMatchSubtitle;

  /// Empty presets library subtitle
  ///
  /// In en, this message translates to:
  /// **'Save tempo, time signature, subdivision, and rehearsal notes for one-tap recall.'**
  String get noPresetsSavedSubtitle;

  /// Button label to clear search filter
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get clearSearchButton;

  /// Button label to create the first preset
  ///
  /// In en, this message translates to:
  /// **'Create Preset'**
  String get createPresetButton;

  /// Title of delete preset confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Delete Preset?'**
  String get deletePresetDialogTitle;

  /// Confirmation message for deleting a preset
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? This action cannot be undone.'**
  String deletePresetDialogMessage(String name);

  /// Warning shown when deleting a preset that belongs to one or more setlists
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Warning: Used in 1 setlist: {setlistNames}. Deleting this preset will remove it from those setlists.} other{Warning: Used in {count} setlists: {setlistNames}. Deleting this preset will remove it from those setlists.}}'**
  String deletePresetSetlistWarning(int count, String setlistNames);

  /// Validation error when saving a preset without a name
  ///
  /// In en, this message translates to:
  /// **'Enter a preset name to save.'**
  String get presetNameRequiredError;

  /// Title of the preset editor sheet when editing
  ///
  /// In en, this message translates to:
  /// **'Edit preset'**
  String get editPresetSheetTitle;

  /// Title of the preset editor sheet when creating
  ///
  /// In en, this message translates to:
  /// **'New preset'**
  String get newPresetSheetTitle;

  /// Tooltip to unstar a preset in editor sheet
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavoritesTooltip;

  /// Tooltip to star a preset in editor sheet
  ///
  /// In en, this message translates to:
  /// **'Mark as favorite'**
  String get markAsFavoriteTooltip;

  /// Input label for preset name
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get presetNameLabel;

  /// Input label for optional preset name in preset editor sheet
  ///
  /// In en, this message translates to:
  /// **'Preset name (optional)'**
  String get presetNameOptionalLabel;

  /// Automatic preset name generated when the user leaves the name blank
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM · {timeSignature}'**
  String presetAutoNameFormat(int bpm, String timeSignature);

  /// Tooltip for closing a modal bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeSheetTooltip;

  /// Label for the compact summary of metronome settings in the preset editor
  ///
  /// In en, this message translates to:
  /// **'Metronome settings'**
  String get presetSettingsSummaryLabel;

  /// Button label to expand detailed musical parameter editors in the preset sheet
  ///
  /// In en, this message translates to:
  /// **'Customize settings'**
  String get customizeParametersButton;

  /// Button label to collapse detailed musical parameter editors in the preset sheet
  ///
  /// In en, this message translates to:
  /// **'Hide options'**
  String get hideParametersButton;

  /// Input placeholder for preset name
  ///
  /// In en, this message translates to:
  /// **'e.g. Opening Groove'**
  String get presetNamePlaceholder;

  /// Input label for optional preset rehearsal note
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get presetNoteLabel;

  /// Input placeholder for preset rehearsal note
  ///
  /// In en, this message translates to:
  /// **'e.g. Count-in at the start'**
  String get presetNotePlaceholder;

  /// Section label for BPM editor in preset sheet
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get tempoSectionLabel;

  /// Tooltip for decrementing BPM in preset editor
  ///
  /// In en, this message translates to:
  /// **'Decrease preset BPM'**
  String get decreasePresetBpmSemantics;

  /// Tooltip for incrementing BPM in preset editor
  ///
  /// In en, this message translates to:
  /// **'Increase preset BPM'**
  String get increasePresetBpmSemantics;

  /// Label showing current beat count in preset editor
  ///
  /// In en, this message translates to:
  /// **'Beats: {count}'**
  String beatsCountLabel(int count);

  /// Switch label for Beat 1 accent in preset editor
  ///
  /// In en, this message translates to:
  /// **'Accent on beat 1'**
  String get accentOnBeat1Label;

  /// Save button label when editing an existing preset
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChangesButton;

  /// Save button label when creating a new preset
  ///
  /// In en, this message translates to:
  /// **'Save Preset'**
  String get savePresetButton;

  /// Header title on the Setlists screen
  ///
  /// In en, this message translates to:
  /// **'Setlists'**
  String get setlistsHeader;

  /// Button label to create a new setlist
  ///
  /// In en, this message translates to:
  /// **'New Setlist'**
  String get newSetlistButton;

  /// Dialog title when creating a setlist
  ///
  /// In en, this message translates to:
  /// **'New Setlist'**
  String get newSetlistDialogTitle;

  /// Dialog title when renaming a setlist
  ///
  /// In en, this message translates to:
  /// **'Rename Setlist'**
  String get renameSetlistDialogTitle;

  /// Title of delete setlist confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Delete Setlist?'**
  String get deleteSetlistDialogTitle;

  /// Confirmation message when deleting a setlist
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? Your saved presets will remain in your library.'**
  String deleteSetlistDialogMessage(String name);

  /// Preview text on an empty setlist card
  ///
  /// In en, this message translates to:
  /// **'Empty setlist — tap to add presets'**
  String get emptySetlistPreview;

  /// Formatted song count in a setlist
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 songs} =1{1 song} other{{count} songs}}'**
  String songCount(int count);

  /// Accessibility label for a setlist card
  ///
  /// In en, this message translates to:
  /// **'{name}, {songCountLabel}'**
  String setlistCardSemantics(String name, String songCountLabel);

  /// Subtitle combining song count and preview text on a setlist card
  ///
  /// In en, this message translates to:
  /// **'{songCountLabel} · {previewText}'**
  String setlistCardSubtitle(String songCountLabel, String previewText);

  /// Button label to activate a setlist on the metronome
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activateSetlistButton;

  /// Tooltip for renaming a specific setlist
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String renameSetlistTooltip(String name);

  /// Tooltip for deleting a specific setlist
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteSetlistTooltip(String name);

  /// Empty state title on Setlists screen
  ///
  /// In en, this message translates to:
  /// **'No setlists yet'**
  String get noSetlistsTitle;

  /// Empty state subtitle on Setlists screen
  ///
  /// In en, this message translates to:
  /// **'Group your saved presets into ordered gig or rehearsal setlists with seamless bar-synced transitions.'**
  String get noSetlistsSubtitle;

  /// Button label to create the first setlist
  ///
  /// In en, this message translates to:
  /// **'Create Setlist'**
  String get createSetlistButton;

  /// Validation error when submitting an empty setlist name
  ///
  /// In en, this message translates to:
  /// **'Enter a setlist name.'**
  String get setlistNameRequiredError;

  /// Input label for setlist name
  ///
  /// In en, this message translates to:
  /// **'Setlist name'**
  String get setlistNameLabel;

  /// Input placeholder for setlist name
  ///
  /// In en, this message translates to:
  /// **'e.g. Friday Gig'**
  String get setlistNamePlaceholder;

  /// Subtitle in setlist detail sheet showing song count and drag hint
  ///
  /// In en, this message translates to:
  /// **'{songCountLabel} · Drag to reorder'**
  String setlistSongCountAndReorderHint(String songCountLabel);

  /// Tooltip for rename button in setlist detail sheet
  ///
  /// In en, this message translates to:
  /// **'Rename setlist'**
  String get renameSetlistGenericTooltip;

  /// Button label to add a preset to the setlist
  ///
  /// In en, this message translates to:
  /// **'Add Preset'**
  String get addPresetButton;

  /// Empty state title inside setlist detail sheet
  ///
  /// In en, this message translates to:
  /// **'This setlist has no songs yet.'**
  String get emptySetlistDetailTitle;

  /// Empty state subtitle inside setlist detail sheet
  ///
  /// In en, this message translates to:
  /// **'Tap \"Add Preset\" above to build your song order.'**
  String get emptySetlistDetailSubtitle;

  /// Tooltip to remove a preset from a setlist
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removePresetTooltip(String name);

  /// Title of the bottom sheet for picking a preset to add to a setlist
  ///
  /// In en, this message translates to:
  /// **'Add preset to setlist'**
  String get addPresetPickerTitle;

  /// Message shown in add-preset picker when no presets exist
  ///
  /// In en, this message translates to:
  /// **'No presets saved yet. Create a preset in the Presets tab first.'**
  String get addPresetPickerEmpty;

  /// Snackbar action label to undo the last operation
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// Snackbar shortcut action label to jump to the Metronome screen
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get goToMetronomeAction;

  /// Tooltip for three-dot overflow menu button
  ///
  /// In en, this message translates to:
  /// **'More actions for {name}'**
  String moreActionsTooltip(String name);

  /// Menu action label to edit an item
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// Menu action label to rename a setlist
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameAction;

  /// Menu action label to duplicate an item
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateAction;

  /// Short action label for swipe-to-remove
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// Short action label to mark an item as favorite
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favoriteAction;

  /// Short action label to remove an item from favorites
  ///
  /// In en, this message translates to:
  /// **'Unfavorite'**
  String get unfavoriteAction;

  /// Menu action label to add a preset to a setlist
  ///
  /// In en, this message translates to:
  /// **'Add to setlist'**
  String get addToSetlistAction;

  /// Menu action label to open the songs list of a setlist
  ///
  /// In en, this message translates to:
  /// **'Open songs'**
  String get openSetlistAction;

  /// Menu action label to activate setlist starting from this song
  ///
  /// In en, this message translates to:
  /// **'Play from here'**
  String get playFromHereAction;

  /// Menu action label to remove a song from a setlist
  ///
  /// In en, this message translates to:
  /// **'Remove from setlist'**
  String get removeFromSetlistAction;

  /// Filter chip label showing all presets
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String filterAllLabel(int count);

  /// Filter chip label showing favorite presets only
  ///
  /// In en, this message translates to:
  /// **'Favorites ({count})'**
  String filterFavoritesLabel(int count);

  /// Empty state title when filtering by favorites and none exist
  ///
  /// In en, this message translates to:
  /// **'No favorite presets yet'**
  String get noFavoritePresetsTitle;

  /// Empty state subtitle when filtering by favorites and none exist
  ///
  /// In en, this message translates to:
  /// **'Tap the star or swipe right on any preset to pin your favorites here.'**
  String get noFavoritePresetsSubtitle;

  /// CTA button to clear the favorites filter
  ///
  /// In en, this message translates to:
  /// **'Show All Presets'**
  String get showAllPresetsButton;

  /// Snackbar confirmation when a preset is loaded
  ///
  /// In en, this message translates to:
  /// **'Loaded \"{name}\"'**
  String presetLoadedSnackbar(String name);

  /// Snackbar confirmation when a preset is duplicated
  ///
  /// In en, this message translates to:
  /// **'Duplicated \"{name}\"'**
  String presetDuplicatedSnackbar(String name);

  /// Snackbar confirmation when a preset is deleted
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String presetDeletedSnackbar(String name);

  /// Snackbar confirmation when a deleted preset was also removed from setlists
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted \"{name}\" (removed from 1 setlist)} other{Deleted \"{name}\" (removed from {count} setlists)}}'**
  String presetDeletedWithSetlistsSnackbar(String name, int count);

  /// Snackbar confirmation when adding a preset to a setlist
  ///
  /// In en, this message translates to:
  /// **'Added \"{presetName}\" to \"{setlistName}\"'**
  String presetAddedToSetlistSnackbar(String presetName, String setlistName);

  /// Title of bottom sheet to pick a setlist for a preset
  ///
  /// In en, this message translates to:
  /// **'Add \"{name}\" to setlist'**
  String selectSetlistForPresetTitle(String name);

  /// Option label to create a new setlist inline
  ///
  /// In en, this message translates to:
  /// **'Create new setlist'**
  String get createNewSetlistOption;

  /// Name template when duplicating a setlist
  ///
  /// In en, this message translates to:
  /// **'{originalName} (Copy)'**
  String setlistCopyName(String originalName);

  /// Snackbar confirmation when a setlist is activated
  ///
  /// In en, this message translates to:
  /// **'Activated \"{name}\"'**
  String setlistActivatedSnackbar(String name);

  /// Snackbar confirmation when a setlist is duplicated
  ///
  /// In en, this message translates to:
  /// **'Duplicated \"{name}\"'**
  String setlistDuplicatedSnackbar(String name);

  /// Snackbar confirmation when a setlist is deleted
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String setlistDeletedSnackbar(String name);

  /// Snackbar confirmation when removing a song from a setlist
  ///
  /// In en, this message translates to:
  /// **'Removed \"{name}\" from setlist'**
  String songRemovedFromSetlistSnackbar(String name);

  /// Snackbar confirmation after adding one or more songs to a setlist
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 song to setlist} other{Added {count} songs to setlist}}'**
  String songsAddedToSetlistSnackbar(int count);

  /// Confirm button label in multi-select preset picker
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add selected} =1{Add 1 song} other{Add {count} songs}}'**
  String addSelectedPresetsButton(int count);

  /// Search input placeholder inside the add-preset picker sheet
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchPresetsInPickerPlaceholder;

  /// Prominent button label on an already active setlist card
  ///
  /// In en, this message translates to:
  /// **'Active · Restart'**
  String get activateSetlistActiveButton;

  /// Disabled button label on an empty setlist card
  ///
  /// In en, this message translates to:
  /// **'Add songs to activate'**
  String get setlistEmptyActionHint;

  /// Section header for app information in Preferences
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSectionHeader;

  /// Title for the app version row in Preferences
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get aboutAppVersionTitle;

  /// Title for the GitHub source code link row in Preferences
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutSourceCodeTitle;

  /// Subtitle for the GitHub source code link row in Preferences
  ///
  /// In en, this message translates to:
  /// **'View on GitHub'**
  String get aboutSourceCodeSubtitle;

  /// Title for the developer credit row in Preferences
  ///
  /// In en, this message translates to:
  /// **'Developed by Mateus Navarro'**
  String get aboutDeveloperTitle;

  /// Subtitle for the developer credit row in Preferences
  ///
  /// In en, this message translates to:
  /// **'GitHub profile'**
  String get aboutDeveloperSubtitle;

  /// Title for the privacy policy link row in Preferences
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPrivacyPolicyTitle;

  /// Snackbar error shown when an external link fails to launch
  ///
  /// In en, this message translates to:
  /// **'Could not open link'**
  String get aboutOpenLinkError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
