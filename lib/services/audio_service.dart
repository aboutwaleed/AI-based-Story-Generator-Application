import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

enum TtsState { playing, stopped, paused, continued }

class AudioService {
  late FlutterTts _flutterTts;
  TtsState _ttsState = TtsState.stopped;

  // Callback for UI updates (optional, but useful)
  Function(TtsState)? onStateChanged; 

  AudioService({this.onStateChanged}) {
    _flutterTts = FlutterTts();
    _initTts();
  }

  void _initTts() {
    // Set up listeners for TTS events
    _flutterTts.setStartHandler(() {
      debugPrint("TTS: Started");
      _ttsState = TtsState.playing;
      onStateChanged?.call(_ttsState);
    });

    _flutterTts.setCompletionHandler(() {
      debugPrint("TTS: Completed");
      _ttsState = TtsState.stopped;
      onStateChanged?.call(_ttsState);
    });

    _flutterTts.setErrorHandler((msg) {
      debugPrint("TTS: Error - $msg");
      _ttsState = TtsState.stopped;
      onStateChanged?.call(_ttsState);
    });

    // Optional: Set language, pitch, rate
    // These can also be set before each speak call if needed
    _setAwaitOptions(); 
  }

  Future<void> _setAwaitOptions() async {
    // Wait for TTS engine to be ready (optional, good practice)
    await _flutterTts.awaitSpeakCompletion(true); 
    // Set default language - check documentation for available languages on target platforms
    // Example: "en-US", "en-GB", "ur-PK" (if supported by device TTS engine)
    await _flutterTts.setLanguage("en-US"); 
    await _flutterTts.setPitch(1.0);   // 0.5 to 1.5
    await _flutterTts.setSpeechRate(0.5); // 0.0 to 1.0 (0.5 is normal)
  }

  TtsState get currentTtsState => _ttsState;

  Future<void> speak(String text) async {
    if (text.isNotEmpty) {
      // If already playing, stop first or handle as per requirement
      if (_ttsState == TtsState.playing) {
        await stop();
      }
      // It's good to re-set options if they might change or if engine was stopped
      await _setAwaitOptions(); 
      var result = await _flutterTts.speak(text);
      if (result == 1) { // speak returns 1 for success, 0 for failure
         // State will be updated by setStartHandler
      } else {
        debugPrint("TTS: Speak command failed to initiate.");
        _ttsState = TtsState.stopped; // Ensure state is correct
        onStateChanged?.call(_ttsState);
      }
    } else {
      debugPrint("TTS: Text to speak is empty.");
    }
  }

  Future<void> stop() async {
    var result = await _flutterTts.stop();
    if (result == 1) {
      _ttsState = TtsState.stopped;
      onStateChanged?.call(_ttsState);
    }
  }

  Future<void> pause() async {
    // Note: Pause functionality might vary across platforms or TTS engines
    var result = await _flutterTts.pause();
    if (result == 1) {
      _ttsState = TtsState.paused;
      onStateChanged?.call(_ttsState);
    }
  }

  // Call this when disposing the widget that uses AudioService, if needed
  // Or if AudioService is a singleton, manage its lifecycle appropriately.
  void disposeTts() {
    _flutterTts.stop(); // Ensure it stops before disposing
  }
}