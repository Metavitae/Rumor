import 'dart:math' as math;

/// Compass heading (degrees clockwise from north, 0-360) of the direction the
/// back of the device faces, from W3C DeviceOrientation alpha/beta/gamma
/// (degrees). Unlike reading alpha alone, this stays correct when the phone
/// is held upright like a camera.
double headingFromOrientation(double alpha, double beta, double gamma) {
  final x = beta * math.pi / 180;
  final y = gamma * math.pi / 180;
  final z = alpha * math.pi / 180;
  final cY = math.cos(y);
  final cZ = math.cos(z);
  final sX = math.sin(x);
  final sY = math.sin(y);
  final sZ = math.sin(z);
  final vx = -cZ * sY - sZ * sX * cY;
  final vy = -sZ * sY + cZ * sX * cY;
  return normalizeDegrees(math.atan2(vx, vy) * 180 / math.pi);
}

double normalizeDegrees(double degrees) {
  final wrapped = degrees % 360;
  return wrapped < 0 ? wrapped + 360 : wrapped;
}

/// Smallest signed angle (-180..180) from [from] to [to], in degrees.
double angleDelta(double from, double to) {
  final d = normalizeDegrees(to - from);
  return d > 180 ? d - 360 : d;
}
