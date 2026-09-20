import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'compass_math.dart';

/// Live compass heading (degrees clockwise from north) from the browser's
/// `deviceorientationabsolute` event (Chrome on Android). Emits nothing if
/// the device has no absolute orientation sensor.
Stream<double> headingStream() {
  late final StreamController<double> controller;
  JSFunction? listener;

  controller = StreamController<double>(
    onListen: () {
      void handle(JSObject event) {
        final alpha = event.getProperty<JSNumber?>('alpha'.toJS)?.toDartDouble;
        final beta = event.getProperty<JSNumber?>('beta'.toJS)?.toDartDouble;
        final gamma = event.getProperty<JSNumber?>('gamma'.toJS)?.toDartDouble;
        if (alpha == null || beta == null || gamma == null) return;
        controller.add(headingFromOrientation(alpha, beta, gamma));
      }

      listener = handle.toJS;
      globalContext.callMethod<JSAny?>(
        'addEventListener'.toJS,
        'deviceorientationabsolute'.toJS,
        listener,
      );
    },
    onCancel: () {
      final l = listener;
      if (l != null) {
        globalContext.callMethod<JSAny?>(
          'removeEventListener'.toJS,
          'deviceorientationabsolute'.toJS,
          l,
        );
      }
    },
  );
  return controller.stream;
}
