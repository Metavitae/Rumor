import 'package:flutter/foundation.dart';

/// App-wide "Vero narration" on/off, shown as the VERO ON / MUTED pill and
/// toggle on the Camera HUD.
class AppNarration {
  AppNarration._();

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
}
