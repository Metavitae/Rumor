import 'package:flutter_compass/flutter_compass.dart';

import 'compass_math.dart';

/// Native (Android) compass heading, degrees clockwise from north.
/// `headingForCameraMode` is the plugin's heading for a phone held upright
/// like a camera, which is how the HUD is used; plain `heading` is the
/// fallback when a device doesn't supply it. Emits nothing if the device
/// has no compass sensor. (The web build reads the browser's orientation
/// event instead — see heading_web.dart.)
Stream<double> headingStream() {
  final events = FlutterCompass.events;
  if (events == null) return const Stream<double>.empty();
  return events
      .map((event) => event.headingForCameraMode ?? event.heading)
      .where((heading) => heading != null)
      .map((heading) => normalizeDegrees(heading!));
}
