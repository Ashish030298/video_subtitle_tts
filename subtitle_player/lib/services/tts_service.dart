import 'package:flutter_tts/flutter_tts.dart';
import 'package:dio/dio.dart';
import '../models/subtitle.dart';

enum TtsMode {
  local,  // Use device TTS
  server, // Use Python backend TTS
}

/// Service for Text-to-Speech functionality
class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  final Dio _dio = Dio();

  TtsMode mode = TtsMode.local;
  String serverUrl = 'http://localhost:5000';

  bool _isInitialized = false;
  bool _isSpeaking = false;

  double rate = 0.5;      // 0.0 - 1.0
  double pitch = 1.0;     // 0.5 - 2.0
  double volume = 1.0;    // 0.0 - 1.0
  String? selectedVoice;

  List<Map<String, String>> availableVoices = [];

  /// Initialize TTS engine
  Future<void> initialize() async {
    if (_isInitialized) return;

    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(rate);
    await _flutterTts.setPitch(pitch);
    await _flutterTts.setVolume(volume);

    // Get available voices
    final voices = await _flutterTts.getVoices;
    if (voices != null) {
      availableVoices = List<Map<String, String>>.from(
        voices.map((v) => Map<String, String>.from(v)),
      );
    }

    _flutterTts.setStartHandler(() {
      _isSpeaking = true;
    });

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
    });

    _flutterTts.setErrorHandler((error) {
      _isSpeaking = false;
      print('TTS Error: $error');
    });

    _isInitialized = true;
  }

  /// Speak text immediately using local TTS
  Future<void> speak(String text) async {
    if (!_isInitialized) await initialize();

    if (_isSpeaking) {
      await stop();
    }

    if (mode == TtsMode.local) {
      await _flutterTts.speak(text);
    } else {
      await _speakViaServer(text);
    }
  }

  /// Speak via Python backend
  Future<void> _speakViaServer(String text) async {
    try {
      await _dio.post(
        '$serverUrl/api/speak-now',
        data: {'text': text},
      );
    } catch (e) {
      print('Server TTS Error: $e');
      // Fallback to local TTS
      await _flutterTts.speak(text);
    }
  }

  /// Stop speaking
  Future<void> stop() async {
    await _flutterTts.stop();
    _isSpeaking = false;
  }

  /// Update speech rate
  Future<void> setRate(double newRate) async {
    rate = newRate;
    await _flutterTts.setSpeechRate(rate);
  }

  /// Update pitch
  Future<void> setPitch(double newPitch) async {
    pitch = newPitch;
    await _flutterTts.setPitch(pitch);
  }

  /// Update volume
  Future<void> setVolume(double newVolume) async {
    volume = newVolume;
    await _flutterTts.setVolume(volume);
  }

  /// Set voice
  Future<void> setVoice(String voiceName) async {
    selectedVoice = voiceName;
    await _flutterTts.setVoice({'name': voiceName, 'locale': 'en-US'});
  }

  /// Set language
  Future<void> setLanguage(String languageCode) async {
    await _flutterTts.setLanguage(languageCode);
  }

  /// Check if server is available
  Future<bool> checkServerHealth() async {
    try {
      final response = await _dio.get(
        '$serverUrl/api/health',
        options: Options(receiveTimeout: const Duration(seconds: 2)),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get voices from server
  Future<List<Map<String, dynamic>>> getServerVoices() async {
    try {
      final response = await _dio.get('$serverUrl/api/voices');
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(response.data['voices']);
      }
    } catch (e) {
      print('Failed to get server voices: $e');
    }
    return [];
  }

  /// Pre-generate TTS audio for subtitles via server
  Future<List<Subtitle>> preGenerateTts(List<Subtitle> subtitles) async {
    try {
      final response = await _dio.post(
        '$serverUrl/api/generate-tts-batch',
        data: {
          'subtitles': subtitles.map((s) => s.toJson()).toList(),
        },
      );

      if (response.statusCode == 200) {
        final audioFiles = response.data['audio_files'] as List;
        for (final audio in audioFiles) {
          final index = audio['index'] as int;
          final sub = subtitles.firstWhere(
            (s) => s.index == index,
            orElse: () => subtitles.first,
          );
          sub.audioUrl = '$serverUrl${audio['audio_url']}';
        }
      }
    } catch (e) {
      print('Pre-generate TTS failed: $e');
    }
    return subtitles;
  }

  bool get isSpeaking => _isSpeaking;

  void dispose() {
    _flutterTts.stop();
  }
}
