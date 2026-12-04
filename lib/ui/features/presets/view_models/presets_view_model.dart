import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/metronome_repository.dart';
import '../../../../data/repositories/preferences_repository.dart';
import '../../../../data/repositories/preset_library_repository.dart';
import '../../../../domain/models/bpm.dart';
import '../../../../domain/models/metronome_state.dart';
import '../../../../domain/models/preset.dart';
import '../../../../domain/models/setlist.dart';
import '../../../../domain/models/subdivision.dart';
import '../../../../domain/models/time_signature.dart';

/// Immutable UI slice for the Presets filter chips row.
class const PresetsFilterState({
  required final int totalCount,
  required final int favoriteCount,
  required final bool favoritesOnly,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PresetsFilterState &&
          other.totalCount == totalCount &&
          other.favoriteCount == favoriteCount &&
          other.favoritesOnly == favoritesOnly);

  @override
  int get hashCode => Object.hash(totalCount, favoriteCount, favoritesOnly);
}

/// Immutable UI slice for the Presets list and active preset highlight.
class const PresetsListState({
  required final List<Preset> filteredPresets,
  required final String? activePresetId,
  required final String searchQuery,
  required final bool favoritesOnly,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PresetsListState &&
          listEquals(other.filteredPresets, filteredPresets) &&
          other.activePresetId == activePresetId &&
          other.searchQuery == searchQuery &&
          other.favoritesOnly == favoritesOnly);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(filteredPresets),
    activePresetId,
    searchQuery,
    favoritesOnly,
  );
}

/// ViewModel for the Presets screen (FR-PRE-01..05, FR-PRE-10..11).
///
/// Consumes [PresetLibraryRepository] and [MetronomeRepository] directly without
/// depending on any sibling ViewModel.
class PresetsViewModel extends ChangeNotifier {
  PresetsViewModel({
    required PresetLibraryRepository repository,
    required MetronomeRepository metronomeRepository,
    PreferencesRepository? preferencesRepository,
  }) : _repository = repository,
       _metronomeRepository = metronomeRepository,
       _preferencesRepository = preferencesRepository {
    final metronomeState = _metronomeRepository.state;
    _lastActivePresetId = metronomeState.activePresetId;
    _isPlayingNotifier = ValueNotifier<bool>(metronomeState.isPlaying);
    _hasSearchQueryNotifier = ValueNotifier<bool>(false);
    _filterStateNotifier = ValueNotifier<PresetsFilterState>(
      _buildFilterState(),
    );
    _listStateNotifier = ValueNotifier<PresetsListState>(_buildListState());

    _librarySubscription = _repository.changes.listen((_) {
      _syncSlices();
      notifyListeners();
    });
    _metronomeSubscription = _metronomeRepository.stateChanges.listen(
      _onMetronomeStateChanged,
    );
  }

  final PresetLibraryRepository _repository;
  final MetronomeRepository _metronomeRepository;
  final PreferencesRepository? _preferencesRepository;

  late final ValueNotifier<bool> _isPlayingNotifier;
  late final ValueNotifier<bool> _hasSearchQueryNotifier;
  late final ValueNotifier<PresetsFilterState> _filterStateNotifier;
  late final ValueNotifier<PresetsListState> _listStateNotifier;

  StreamSubscription<void>? _librarySubscription;
  StreamSubscription<MetronomeState>? _metronomeSubscription;
  String _searchQuery = '';
  bool _favoritesOnly = false;
  String? _lastActivePresetId;

  /// Reactive playback flag for subtle live indicators on the active card
  /// without rebuilding the entire preset list on beat ticks or play toggles.
  ValueListenable<bool> get isPlayingListenable => _isPlayingNotifier;

  /// Whether the search input currently has text (drives the trailing clear button).
  ValueListenable<bool> get hasSearchQueryListenable => _hasSearchQueryNotifier;

  /// Granular slice for the All / Favorites filter chips.
  ValueListenable<PresetsFilterState> get filterStateListenable =>
      _filterStateNotifier;

  /// Granular slice for the filtered preset list and active preset ID.
  ValueListenable<PresetsListState> get listStateListenable =>
      _listStateNotifier;

  /// Current search query entered by the user (FR-PRE-05).
  String get searchQuery => _searchQuery;

  /// Whether the list is filtered to show only favorite presets.
  bool get favoritesOnly => _favoritesOnly;

  /// All presets sorted with favorites first (FR-PRE-04).
  List<Preset> get allPresets => _repository.presets;

  /// All saved setlists so a preset can be added directly to one.
  List<Setlist> get setlists => _repository.setlists;

  /// Number of presets marked as favorite.
  int get favoriteCount =>
      _repository.presets.where((preset) => preset.isFavorite).length;

  /// Filtered presets matching [searchQuery] and [favoritesOnly], with
  /// favorites listed first (FR-PRE-04, FR-PRE-05).
  List<Preset> get filteredPresets {
    final matching = _repository.searchPresets(_searchQuery);
    if (!_favoritesOnly) return matching;
    return List<Preset>.unmodifiable(
      matching.where((preset) => preset.isFavorite),
    );
  }

  /// Identifier of the currently loaded preset, if any.
  String? get activePresetId => _metronomeRepository.state.activePresetId;

  /// Current metronome state defaults for pre-populating a new preset.
  Bpm get currentBpm => _metronomeRepository.state.bpm;
  TimeSignature get currentTimeSignature =>
      _metronomeRepository.state.timeSignature;
  Subdivision get currentSubdivision => _metronomeRepository.state.subdivision;
  bool get currentAccentEnabled => _metronomeRepository.state.isAccentEnabled;

  /// Updates the search query and notifies listeners (FR-PRE-05).
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _syncSlices();
    notifyListeners();
  }

  /// Toggles filtering by favorites only.
  void setFavoritesOnly(bool value) {
    if (_favoritesOnly == value) return;
    _favoritesOnly = value;
    _syncSlices();
    notifyListeners();
  }

  /// Clears active search query and favorites filter.
  void clearFilters() {
    if (_searchQuery.isEmpty && !_favoritesOnly) return;
    _searchQuery = '';
    _favoritesOnly = false;
    _syncSlices();
    notifyListeners();
  }

  /// Loads [preset] with one tap without leaving the Presets view (FR-PRE-02).
  void loadPreset(Preset preset) {
    _metronomeRepository.applyPreset(preset);
    _preferencesRepository?.setAccentEnabled(preset.isAccentEnabled);
    _lastActivePresetId = _metronomeRepository.state.activePresetId;
    _syncSlices();
    notifyListeners();
  }

  /// Creates a new preset (FR-PRE-01, FR-PRE-11).
  Future<Preset> createPreset({
    required String name,
    required Bpm bpm,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
    required bool isAccentEnabled,
    bool isFavorite = false,
    String note = '',
  }) {
    return _repository.createPreset(
      name: name,
      bpm: bpm,
      timeSignature: timeSignature,
      subdivision: subdivision,
      isAccentEnabled: isAccentEnabled,
      isFavorite: isFavorite,
      note: note,
    );
  }

  /// Updates an existing preset (FR-PRE-03).
  Future<Preset> updatePreset(Preset updated) {
    return _repository.updatePreset(updated);
  }

  /// Duplicates the preset identified by [id] with [duplicatedName] (FR-PRE-03).
  Future<Preset> duplicatePreset(String id, {required String duplicatedName}) {
    return _repository.duplicatePreset(id, duplicatedName: duplicatedName);
  }

  /// Toggles favorite status for [id] (FR-PRE-04).
  Future<Preset?> toggleFavorite(String id) {
    return _repository.toggleFavorite(id);
  }

  /// Deletes [id] and removes all references to it from setlists
  /// (FR-PRE-03, Section 6.3).
  Future<void> deletePreset(String id) {
    return _repository.deletePreset(id);
  }

  /// Deletes [id] and returns a [DeletedPresetRecord] so the deletion can be
  /// undone losslessly.
  Future<DeletedPresetRecord?> deletePresetWithUndo(String id) {
    return _repository.deletePresetWithUndo(id);
  }

  /// Restores a deleted preset along with its setlist references and optional
  /// active state.
  Future<void> restoreDeletedPreset(
    DeletedPresetRecord record, {
    bool wasActive = false,
  }) async {
    await _repository.restoreDeletedPreset(record);
    if (wasActive) {
      loadPreset(record.preset);
    }
  }

  /// Appends [presetId] to [setlistId] and returns the updated setlist.
  Future<Setlist> addPresetToSetlist(String setlistId, String presetId) {
    return _repository.addPresetToSetlist(setlistId, presetId);
  }

  /// Removes the preset entry at [index] from [setlistId] (used for Undo).
  Future<Setlist> removePresetAtFromSetlist(String setlistId, int index) {
    return _repository.removePresetAtFromSetlist(setlistId, index);
  }

  /// Creates a new setlist (optionally pre-populated with [presetIds]).
  Future<Setlist> createSetlist({
    required String name,
    List<String> presetIds = const [],
  }) {
    return _repository.createSetlist(name: name, presetIds: presetIds);
  }

  /// Deletes [setlistId] (used for Undo when a new setlist was created inline).
  Future<void> deleteSetlist(String setlistId) {
    return _repository.deleteSetlist(setlistId);
  }

  /// Returns all setlists referencing [id] so delete flows can inform the user
  /// (FR-PRE-10).
  List<Setlist> setlistsContainingPreset(String id) {
    return _repository.findSetlistsContainingPreset(id);
  }

  void _onMetronomeStateChanged(MetronomeState state) {
    _isPlayingNotifier.value = state.isPlaying;

    if (state.activePresetId == _lastActivePresetId) return;
    _lastActivePresetId = state.activePresetId;
    _syncSlices();
    notifyListeners();
  }

  void _syncSlices() {
    _hasSearchQueryNotifier.value = _searchQuery.isNotEmpty;
    _filterStateNotifier.value = _buildFilterState();
    _listStateNotifier.value = _buildListState();
  }

  PresetsFilterState _buildFilterState() => PresetsFilterState(
    totalCount: _repository.presets.length,
    favoriteCount: favoriteCount,
    favoritesOnly: _favoritesOnly,
  );

  PresetsListState _buildListState() => PresetsListState(
    filteredPresets: filteredPresets,
    activePresetId: activePresetId,
    searchQuery: _searchQuery,
    favoritesOnly: _favoritesOnly,
  );

  @override
  void dispose() {
    _librarySubscription?.cancel();
    _metronomeSubscription?.cancel();
    _isPlayingNotifier.dispose();
    _hasSearchQueryNotifier.dispose();
    _filterStateNotifier.dispose();
    _listStateNotifier.dispose();
    super.dispose();
  }
}
