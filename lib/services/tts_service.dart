import 'package:flutter_tts/flutter_tts.dart';

/// Thin wrapper around flutter_tts so a gossip card can narrate its own
/// variant using that variant's stored pitch/rate rather than a fixed
/// app-wide default.
class TtsService {
  TtsService() : _tts = FlutterTts();

  final FlutterTts _tts;

  Future<void> speak(String text, {double? pitch, double? rate}) async {
    await _tts.setPitch(pitch ?? 1.0);
    await _tts.setSpeechRate(rate ?? 0.5);
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}
