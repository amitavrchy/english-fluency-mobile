import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reads English aloud with the phone's built-in voice (no network, no AI).
class Speech {
  Speech() {
    _tts.setLanguage('en-GB');
    _tts.setSpeechRate(0.45);
  }

  final FlutterTts _tts = FlutterTts();

  Future<void> say(String text, {bool slow = false}) async {
    await _tts.stop();
    await _tts.setSpeechRate(slow ? 0.3 : 0.45);
    await _tts.speak(text);
  }

  /// Completes when the phrase has been spoken, for practice calls.
  Future<void> sayAndWait(String text) async {
    await _tts.awaitSpeakCompletion(true);
    await say(text);
  }

  Future<void> stop() => _tts.stop();
}

final speechProvider = Provider<Speech>((ref) => Speech());
