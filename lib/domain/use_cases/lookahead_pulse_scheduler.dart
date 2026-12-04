import '../models/bpm.dart';
import '../models/scheduled_pulse.dart';
import '../models/subdivision.dart';
import '../models/time_signature.dart';
import 'click_scheduler.dart';

/// Pure-Dart lookahead pulse scheduler with drift-free anchor arithmetic
/// (NFR-MAN-01, NFR-LAT-02, FR-BPM-04, FR-PRE-09).
///
/// Plans pulses onto an arbitrary monotonic audio clock (such as SoLoud's
/// sample-accurate engine clock) up to `now + lookahead`. Every pulse time is
/// computed directly from an anchor (`anchorTime + pulseOffset(n)`) rather than
/// accumulating rounded intervals, eliminating cumulative timing drift over
/// arbitrarily long sessions.
///
/// Supports rolling back future, not-yet-committed pulses when configuration
/// changes mid-playback so tempo, meter, accent, or timbre updates apply on the
/// next pulse without cutting already-playing clicks.
class LookaheadPulseScheduler {
  LookaheadPulseScheduler({
    ClickScheduler clickScheduler = const ClickScheduler(),
  }) : _clickScheduler = clickScheduler;

  static const Duration _historyRetention = Duration(milliseconds: 500);

  final ClickScheduler _clickScheduler;
  final List<_CursorSnapshot> _history = [];

  bool _isRunning = false;
  Bpm _bpm = Bpm.initial;
  TimeSignature _timeSignature = TimeSignature.fourFour;
  Subdivision _subdivision = Subdivision.none;
  bool _isAccentEnabled = true;

  Bpm? _pendingBpm;
  TimeSignature? _pendingTimeSignature;
  Subdivision? _pendingSubdivision;
  bool? _pendingAccentEnabled;

  Duration _sessionStartTime = Duration.zero;
  Duration _anchorTime = Duration.zero;
  int _pulsesSinceAnchor = 0;
  int _nextBeat = 0;
  int _nextSubdivision = 0;

  Duration? _lastScheduledTime;
  Duration? _lastPrunedPulseTime;

  bool get isRunning => _isRunning;
  Bpm get bpm => _bpm;
  TimeSignature get timeSignature => _timeSignature;
  Subdivision get subdivision => _subdivision;
  bool get isAccentEnabled => _isAccentEnabled;

  bool get hasPendingBarConfiguration =>
      _pendingBpm != null ||
      _pendingTimeSignature != null ||
      _pendingSubdivision != null ||
      _pendingAccentEnabled != null;

  /// Scheduled audio timestamp of the next pulse that will be emitted.
  Duration get nextPulseTime => _computeNextPulseTime();

  /// Starts a new playback session anchored at [startTime] on Beat 1.
  void start({
    required Duration startTime,
    required Bpm bpm,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
    bool isAccentEnabled = true,
  }) {
    _history.clear();
    _clearPendingConfiguration();
    _bpm = bpm;
    _timeSignature = timeSignature;
    _subdivision = subdivision;
    _isAccentEnabled = isAccentEnabled;
    _sessionStartTime = startTime;
    _anchorTime = startTime;
    _pulsesSinceAnchor = 0;
    _nextBeat = 0;
    _nextSubdivision = 0;
    _lastScheduledTime = null;
    _lastPrunedPulseTime = null;
    _isRunning = true;
  }

  /// Stops scheduling and resets beat/subdivision counters to Beat 1.
  void stop() {
    _isRunning = false;
    _history.clear();
    _clearPendingConfiguration();
    _pulsesSinceAnchor = 0;
    _nextBeat = 0;
    _nextSubdivision = 0;
    _lastScheduledTime = null;
    _lastPrunedPulseTime = null;
  }

  /// Generates all pulses whose audio timestamp falls within `[now, now + lookahead]`.
  ///
  /// If the caller fell behind by more than [maxCatchUpLateness] (e.g. after an
  /// OS stall), the timeline re-anchors to [now] instead of emitting a burst of
  /// stacked past pulses.
  List<ScheduledPulse> schedulePending({
    required Duration now,
    required Duration lookahead,
    Duration maxCatchUpLateness = const Duration(milliseconds: 25),
  }) {
    if (!_isRunning) return const [];

    _pruneHistory(now);

    var pulseTime = _computeNextPulseTime();
    if (_lastScheduledTime != null && pulseTime < now - maxCatchUpLateness) {
      _anchorTime = now;
      _pulsesSinceAnchor = 0;
      pulseTime = now;
    }

    final horizon = now + lookahead;
    final pulses = <ScheduledPulse>[];

    while (pulseTime <= horizon) {
      _history.add(
        _CursorSnapshot(
          audioTime: pulseTime,
          anchorTime: _anchorTime,
          pulsesSinceAnchor: _pulsesSinceAnchor,
          nextBeat: _nextBeat,
          nextSubdivision: _nextSubdivision,
          bpm: _bpm,
          timeSignature: _timeSignature,
          subdivision: _subdivision,
          isAccentEnabled: _isAccentEnabled,
          pendingBpm: _pendingBpm,
          pendingTimeSignature: _pendingTimeSignature,
          pendingSubdivision: _pendingSubdivision,
          pendingAccentEnabled: _pendingAccentEnabled,
        ),
      );

      if (_nextBeat == 0 &&
          _nextSubdivision == 0 &&
          hasPendingBarConfiguration) {
        final timingChanged =
            (_pendingBpm != null && _pendingBpm != _bpm) ||
            (_pendingSubdivision != null &&
                _pendingSubdivision != _subdivision);
        if (_pendingBpm != null) _bpm = _pendingBpm!;
        if (_pendingTimeSignature != null) {
          _timeSignature = _pendingTimeSignature!;
        }
        if (_pendingSubdivision != null) _subdivision = _pendingSubdivision!;
        if (_pendingAccentEnabled != null) {
          _isAccentEnabled = _pendingAccentEnabled!;
        }
        _clearPendingConfiguration();
        if (timingChanged) {
          _anchorTime = pulseTime;
          _pulsesSinceAnchor = 0;
        }
      }

      final accent = _clickScheduler.resolveAccent(
        timeSignature: _timeSignature,
        beatIndex: _nextBeat,
        subdivisionIndex: _nextSubdivision,
        isAccentEnabled: _isAccentEnabled,
      );

      final sessionTimestamp = pulseTime >= _sessionStartTime
          ? pulseTime - _sessionStartTime
          : Duration.zero;

      pulses.add(
        ScheduledPulse(
          audioTime: pulseTime,
          beatIndex: _nextBeat,
          subdivisionIndex: _nextSubdivision,
          accent: accent,
          sessionTimestamp: sessionTimestamp,
        ),
      );

      _lastScheduledTime = pulseTime;
      _pulsesSinceAnchor++;

      final nextPos = _clickScheduler.nextPulsePosition(
        currentBeat: _nextBeat,
        currentSubdivision: _nextSubdivision,
        timeSignature: _timeSignature,
        subdivision: _subdivision,
      );
      _nextBeat = nextPos.beatIndex;
      _nextSubdivision = nextPos.subdivisionIndex;

      pulseTime = _computeNextPulseTime();
    }

    return pulses;
  }

  /// Whether any already-planned future pulse strictly after [cutoff] applied a
  /// pending bar configuration change (so the scheduler's current lookahead
  /// cursor differs from the committed configuration at [cutoff]).
  bool hasFutureConfigurationChangeAfter(Duration cutoff) {
    for (final snap in _history) {
      if (snap.audioTime > cutoff &&
          (snap.bpm != _bpm ||
              snap.timeSignature != _timeSignature ||
              snap.subdivision != _subdivision ||
              snap.isAccentEnabled != _isAccentEnabled)) {
        return true;
      }
    }
    return false;
  }

  /// Rolls back every previously planned pulse strictly after [cutoff],
  /// restoring the exact cursor and pending-bar state from right before the
  /// first rolled-back pulse.
  ///
  /// Returns `true` if at least one planned pulse was rolled back.
  bool rollbackAfter(Duration cutoff) {
    if (!_isRunning) return false;

    final firstCancelledIndex = _history.indexWhere(
      (entry) => entry.audioTime > cutoff,
    );
    if (firstCancelledIndex == -1) return false;

    final snap = _history[firstCancelledIndex];
    _anchorTime = snap.anchorTime;
    _pulsesSinceAnchor = snap.pulsesSinceAnchor;
    _nextBeat = snap.nextBeat;
    _nextSubdivision = snap.nextSubdivision;
    _bpm = snap.bpm;
    _timeSignature = snap.timeSignature;
    _subdivision = snap.subdivision;
    _isAccentEnabled = snap.isAccentEnabled;
    _pendingBpm = snap.pendingBpm;
    _pendingTimeSignature = snap.pendingTimeSignature;
    _pendingSubdivision = snap.pendingSubdivision;
    _pendingAccentEnabled = snap.pendingAccentEnabled;

    _lastScheduledTime = firstCancelledIndex > 0
        ? _history[firstCancelledIndex - 1].audioTime
        : _lastPrunedPulseTime;

    _history.removeRange(firstCancelledIndex, _history.length);
    return true;
  }

  /// Updates active configuration immediately.
  ///
  /// When running and [bpm] or [subdivision] changes, re-anchors the pulse
  /// grid from the last committed pulse (or [reanchorCutoff] if the next
  /// pulse under the new tempo would already be in the past).
  void updateConfiguration({
    Bpm? bpm,
    TimeSignature? timeSignature,
    Subdivision? subdivision,
    bool? isAccentEnabled,
    Duration? reanchorCutoff,
  }) {
    final bpmChanged = bpm != null && bpm != _bpm;
    final subdivisionChanged =
        subdivision != null && subdivision != _subdivision;

    if (bpm != null) {
      _bpm = bpm;
      _pendingBpm = null;
    }
    if (timeSignature != null) {
      _timeSignature = timeSignature;
      _pendingTimeSignature = null;
      if (_nextBeat >= _timeSignature.numerator) {
        _nextBeat = 0;
      }
    }
    if (subdivision != null) {
      _pendingSubdivision = null;
      if (subdivision != _subdivision) {
        _subdivision = subdivision;
        if (_nextSubdivision >= _subdivision.pulsesPerBeat) {
          _nextSubdivision = 0;
        }
      }
    }
    if (isAccentEnabled != null) {
      _isAccentEnabled = isAccentEnabled;
      _pendingAccentEnabled = null;
    }

    if (_isRunning && (bpmChanged || subdivisionChanged)) {
      _reanchorForTimingChange(reanchorCutoff: reanchorCutoff);
    }
  }

  /// Schedules a configuration transition to take effect on the next downbeat
  /// (`beatIndex == 0 && subdivisionIndex == 0`).
  void scheduleNextBarConfiguration({
    Bpm? bpm,
    TimeSignature? timeSignature,
    Subdivision? subdivision,
    bool? isAccentEnabled,
  }) {
    if (!_isRunning) {
      _clearPendingConfiguration();
      updateConfiguration(
        bpm: bpm,
        timeSignature: timeSignature,
        subdivision: subdivision,
        isAccentEnabled: isAccentEnabled,
      );
      return;
    }
    if (bpm != null) _pendingBpm = bpm;
    if (timeSignature != null) _pendingTimeSignature = timeSignature;
    if (subdivision != null) _pendingSubdivision = subdivision;
    if (isAccentEnabled != null) _pendingAccentEnabled = isAccentEnabled;
  }

  Duration _computeNextPulseTime() {
    return _anchorTime +
        _clickScheduler.pulseOffset(
          pulseIndex: _pulsesSinceAnchor,
          bpm: _bpm,
          subdivision: _subdivision,
        );
  }

  void _reanchorForTimingChange({Duration? reanchorCutoff}) {
    final lastTime = _lastScheduledTime;
    if (lastTime == null) {
      _pulsesSinceAnchor = 0;
      return;
    }

    final nextInterval = _clickScheduler.pulseInterval(
      bpm: _bpm,
      subdivision: _subdivision,
    );
    final candidate = lastTime + nextInterval;

    if (reanchorCutoff != null && candidate < reanchorCutoff) {
      _anchorTime = reanchorCutoff;
      _pulsesSinceAnchor = 0;
    } else {
      _anchorTime = lastTime;
      _pulsesSinceAnchor = 1;
    }
  }

  void _pruneHistory(Duration now) {
    final pruneBefore = now - _historyRetention;
    var removeCount = 0;
    while (removeCount < _history.length &&
        _history[removeCount].audioTime < pruneBefore) {
      _lastPrunedPulseTime = _history[removeCount].audioTime;
      removeCount++;
    }
    if (removeCount > 0) {
      _history.removeRange(0, removeCount);
    }
  }

  void _clearPendingConfiguration() {
    _pendingBpm = null;
    _pendingTimeSignature = null;
    _pendingSubdivision = null;
    _pendingAccentEnabled = null;
  }
}

class const _CursorSnapshot({
  required final Duration audioTime,
  required final Duration anchorTime,
  required final int pulsesSinceAnchor,
  required final int nextBeat,
  required final int nextSubdivision,
  required final Bpm bpm,
  required final TimeSignature timeSignature,
  required final Subdivision subdivision,
  required final bool isAccentEnabled,
  required final Bpm? pendingBpm,
  required final TimeSignature? pendingTimeSignature,
  required final Subdivision? pendingSubdivision,
  required final bool? pendingAccentEnabled,
});
