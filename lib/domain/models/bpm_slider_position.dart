/// Domain representation of the horizontal side where the vertical BPM slider
/// is anchored on the main Metronome screen (right-handed vs. left-handed).
///
/// Kept as pure Dart with zero Flutter dependencies (NFR-MAN-01).
enum const BpmSliderPosition(final String code) {
  left('left'),
  right('right');

  /// Resolves a [BpmSliderPosition] from its persisted [code], defaulting to
  /// [BpmSliderPosition.right].
  static BpmSliderPosition fromCode(String? code) {
    return switch (code) {
      'left' => BpmSliderPosition.left,
      _ => BpmSliderPosition.right,
    };
  }
}
