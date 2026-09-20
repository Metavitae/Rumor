import 'package:flutter_test/flutter_test.dart';
import 'package:rumor/services/compass_math.dart';

void main() {
  group('headingFromOrientation', () {
    test('phone upright facing north', () {
      expect(headingFromOrientation(0, 90, 0), closeTo(0, 0.001));
    });

    test('phone upright turned a quarter-turn counter-clockwise faces west', () {
      expect(headingFromOrientation(90, 90, 0), closeTo(270, 0.001));
    });

    test('phone flat facing north', () {
      expect(headingFromOrientation(0, 0, 0), closeTo(0, 0.001));
    });
  });

  group('angleDelta', () {
    test('wraps across north', () {
      expect(angleDelta(359, 1), closeTo(2, 0.001));
      expect(angleDelta(1, 359), closeTo(-2, 0.001));
    });
  });

  test('normalizeDegrees keeps 0..360', () {
    expect(normalizeDegrees(-10), closeTo(350, 0.001));
    expect(normalizeDegrees(370), closeTo(10, 0.001));
  });
}
