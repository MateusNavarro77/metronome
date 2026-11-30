import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/domain/models/bpm_slider_position.dart';

void main() {
  group('BpmSliderPosition', () {
    test('contains expected enum values and persisted codes', () {
      check(BpmSliderPosition.values)
          .deepEquals([BpmSliderPosition.left, BpmSliderPosition.right]);
      check(BpmSliderPosition.left.code).equals('left');
      check(BpmSliderPosition.right.code).equals('right');
    });

    test('fromCode resolves known codes and defaults to right', () {
      check(BpmSliderPosition.fromCode('left')).equals(BpmSliderPosition.left);
      check(BpmSliderPosition.fromCode('right'))
          .equals(BpmSliderPosition.right);
      check(BpmSliderPosition.fromCode(null)).equals(BpmSliderPosition.right);
      check(BpmSliderPosition.fromCode('unknown'))
          .equals(BpmSliderPosition.right);
    });
  });
}
