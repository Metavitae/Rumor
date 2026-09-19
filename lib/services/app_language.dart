import 'package:flutter/foundation.dart';

/// App-wide EN/ES selection, shared so the toggle set on the gossip card
/// screen also applies to screens pushed from it (Spill, etc.) instead of
/// resetting to English on navigation.
class AppLanguage {
  AppLanguage._();

  static final ValueNotifier<String> current = ValueNotifier<String>('en');
}
