import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/metronome_repository.dart';
import '../../../../data/repositories/preferences_repository.dart';
import '../../../../data/repositories/preset_library_repository.dart';
import '../../../../domain/models/metronome_state.dart';
import '../../../../domain/models/preset.dart';
import '../../../../domain/models/setlist.dart';

/// Immutable UI slice for the Setlists list and active setlist highlight.
class const SetlistsViewState({
  required final List<Setlist> setlists,
  required final String? activeSetlistId,
  required final int activeSetlistIndex,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SetlistsViewState &&
          listEquals(other.setlists, setlists) &&
          other.activeSetlistId == activeSetlistId &&
          other.activeSetlistIndex == activeSetlistIndex);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(setlists),
    activeSetlistId,
    activeSetlistIndex,
  );
}

/// ViewModel for the Setlists screen and Setlist Detail editor (FR-PRE-06..09).
///
/// Consumes [PresetLibraryRepository] and [MetronomeRepository] directly without
/// depending on any sibling ViewModel.
class SetlistsViewModel extends ChangeNotifier {
  SetlistsViewModel({
    required PresetLibraryRepository repository,
    required MetronomeRepository metronomeRepository,
    PreferencesRepository? preferencesRepository,
  }) : _repository = repository,
       _metronomeRepository = metronomeRepository,
       _preferencesRepository = preferencesRepository {
    final metronomeState = _metronomeRepository.state;
    _lastActiveSetlistId = metronomeState.activeSetlistId;
    _lastActiveSetlistIndex = activeSetlistIndex;
    _isPlayingNotifier = ValueNotifier<bool>(metronomeState.isPlaying);
    _setlistsStateNotifier = ValueNotifier<SetlistsViewState>(
      _buildSetlistsState(),
    );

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
  late final ValueNotifier<SetlistsViewState> _setlistsStateNotifier;

  StreamSubscription<void>? _librarySubscription;
  StreamSubscription<MetronomeState>? _metronomeSubscription;
  String? _lastActiveSetlistId;
  int _lastActiveSetlistIndex = 0;

  /// Reactive playback flag for subtle live indicators on the active card
  /// without rebuilding the entire setlist screen on beat ticks or play toggles.
  ValueListenable<bool> get isPlayingListenable => _isPlayingNotifier;

  /// Granular slice for the setlist list and active setlist selection.
  ValueListenable<SetlistsViewState> get setlistsStateListenable =>
      _setlistsStateNotifier;

  /// All saved setlists.
  List<Setlist> get setlists => _repository.setlists;

  /// All available presets in the library (favorites first) for adding to setlists.
  List<Preset> get availablePresets => _repository.presets;

  /// Identifier of the currently active setlist, if any.
  String? get activeSetlistId => _metronomeRepository.state.activeSetlistId;

  /// 0-based active song index within the active setlist.
  int get activeSetlistIndex {
    final id = activeSetlistId;
    if (id == null) return 0;
    final setlist = _repository.getSetlistById(id);
    if (setlist == null) return 0;
    final presets = resolvePresetsForSetlist(setlist);
    if (presets.isEmpty) return 0;
    return _metronomeRepository.state.activeSetlistIndex.clamp(
      0,
      presets.length - 1,
    );
  }

  /// Retrieves a fresh copy of a setlist by [id].
  Setlist? getSetlistById(String id) => _repository.getSetlistById(id);

  /// Resolves the ordered list of [Preset] objects referenced by [setlist].
  List<Preset> resolvePresetsForSetlist(Setlist setlist) {
    final resolved = <Preset>[];
    for (final presetId in setlist.presetIds) {
      final preset = _repository.getPresetById(presetId);
      if (preset != null) {
        resolved.add(preset);
      }
    }
    return List<Preset>.unmodifiable(resolved);
  }

  /// Creates a new setlist (FR-PRE-06).
  Future<Setlist> createSetlist({
    required String name,
    List<String> presetIds = const [],
  }) {
    return _repository.createSetlist(name: name, presetIds: presetIds);
  }

  /// Renames an existing setlist (FR-PRE-06).
  Future<Setlist> renameSetlist(String setlistId, String newName) {
    return _repository.renameSetlist(setlistId, newName);
  }

  /// Duplicates an existing setlist with [duplicatedName].
  Future<Setlist> duplicateSetlist(
    String setlistId, {
    required String duplicatedName,
  }) {
    return _repository.duplicateSetlist(
      setlistId,
      duplicatedName: duplicatedName,
    );
  }

  /// Deletes a setlist without deleting its referenced presets (FR-PRE-06).
  Future<void> deleteSetlist(String setlistId) {
    return _repository.deleteSetlist(setlistId);
  }

  /// Deletes a setlist and returns a [DeletedSetlistRecord] for lossless Undo.
  Future<DeletedSetlistRecord?> deleteSetlistWithUndo(String setlistId) {
    return _repository.deleteSetlistWithUndo(setlistId);
  }

  /// Restores a previously deleted setlist (and re-activates it if needed).
  Future<void> restoreDeletedSetlist(
    DeletedSetlistRecord record, {
    bool wasActive = false,
    int previousActiveIndex = 0,
  }) async {
    await _repository.restoreDeletedSetlist(record);
    if (wasActive) {
      activateSetlist(record.setlist, initialIndex: previousActiveIndex);
    }
  }

  /// Appends [presetId] to [setlistId] (FR-PRE-07).
  Future<Setlist> addPresetToSetlist(String setlistId, String presetId) {
    return _repository.addPresetToSetlist(setlistId, presetId);
  }

  /// Appends multiple [presetIds] to [setlistId] in one batch operation.
  Future<Setlist> addPresetsToSetlist(
    String setlistId,
    List<String> presetIds,
  ) {
    return _repository.addPresetsToSetlist(setlistId, presetIds);
  }

  /// Removes [count] entries starting at [startIndex] from [setlistId] (for Undo).
  Future<Setlist> removePresetRangeFromSetlist(
    String setlistId,
    int startIndex,
    int count,
  ) {
    return _repository.removePresetRangeFromSetlist(
      setlistId,
      startIndex,
      count,
    );
  }

  /// Removes the preset entry at [index] from [setlistId] (FR-PRE-07).
  Future<Setlist> removePresetAt(String setlistId, int index) {
    return _repository.removePresetAtFromSetlist(setlistId, index);
  }

  /// Removes the preset entry at [index] from [setlistId] and returns an undo record.
  Future<RemovedSetlistEntryRecord?> removePresetAtWithUndo(
    String setlistId,
    int index,
  ) {
    return _repository.removePresetAtWithUndo(setlistId, index);
  }

  /// Restores a previously removed preset entry back to its exact index.
  Future<Setlist> restoreRemovedPreset(RemovedSetlistEntryRecord record) {
    return _repository.insertPresetInSetlist(
      record.setlistId,
      record.index,
      record.presetId,
    );
  }

  /// Reorders presets inside [setlistId] (FR-PRE-07).
  Future<Setlist> reorderPresets(String setlistId, int oldIndex, int newIndex) {
    return _repository.reorderSetlistPresets(setlistId, oldIndex, newIndex);
  }

  /// Activates [setlist] starting at [initialIndex] (FR-PRE-08, FR-PRE-09).
  void activateSetlist(Setlist setlist, {int initialIndex = 0}) {
    final resolved = resolvePresetsForSetlist(setlist);
    if (resolved.isEmpty) return;
    final targetIndex = initialIndex.clamp(0, resolved.length - 1);
    final preset = resolved[targetIndex];
    _metronomeRepository.activateSetlist(
      setlistId: setlist.id,
      index: targetIndex,
      preset: preset,
    );
    _preferencesRepository?.setAccentEnabled(preset.isAccentEnabled);
    _lastActiveSetlistId = _metronomeRepository.state.activeSetlistId;
    _lastActiveSetlistIndex = activeSetlistIndex;
    _syncSlices();
    notifyListeners();
  }

  /// Deactivates any active setlist.
  void deactivateSetlist() {
    _metronomeRepository.deactivateSetlist();
    _lastActiveSetlistId = _metronomeRepository.state.activeSetlistId;
    _lastActiveSetlistIndex = activeSetlistIndex;
    _syncSlices();
    notifyListeners();
  }

  void _onMetronomeStateChanged(MetronomeState state) {
    _isPlayingNotifier.value = state.isPlaying;

    final currentSetlistId = state.activeSetlistId;
    final currentSetlistIndex = activeSetlistIndex;
    if (currentSetlistId == _lastActiveSetlistId &&
        currentSetlistIndex == _lastActiveSetlistIndex) {
      return;
    }
    _lastActiveSetlistId = currentSetlistId;
    _lastActiveSetlistIndex = currentSetlistIndex;
    _syncSlices();
    notifyListeners();
  }

  void _syncSlices() {
    _setlistsStateNotifier.value = _buildSetlistsState();
  }

  SetlistsViewState _buildSetlistsState() => SetlistsViewState(
    setlists: _repository.setlists,
    activeSetlistId: activeSetlistId,
    activeSetlistIndex: activeSetlistIndex,
  );

  @override
  void dispose() {
    _librarySubscription?.cancel();
    _metronomeSubscription?.cancel();
    _isPlayingNotifier.dispose();
    _setlistsStateNotifier.dispose();
    super.dispose();
  }
}
