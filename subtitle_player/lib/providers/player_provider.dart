import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import '../models/subtitle.dart';
import '../services/tts_service.dart';
import '../services/subtitle_service.dart';
import 'dart:io';

/// State management for video player with TTS subtitles
class PlayerProvider extends ChangeNotifier {
  VideoPlayerController? _videoController;
  final TtsService _ttsService = TtsService();
  final SubtitleService _subtitleService = SubtitleService();

  List<Subtitle> _subtitles = [];
  Subtitle? _currentSubtitle;
  Subtitle? _lastSpokenSubtitle;

  bool _isInitialized = false;
  bool _isTtsEnabled = true;
  bool _isLoading = false;
  String? _errorMessage;

  double _videoVolume = 0.3; // Reduced for TTS overlay
  double _ttsRate = 0.5;
  double _ttsPitch = 1.0;

  // Getters
  VideoPlayerController? get videoController => _videoController;
  List<Subtitle> get subtitles => _subtitles;
  Subtitle? get currentSubtitle => _currentSubtitle;
  bool get isInitialized => _isInitialized;
  bool get isTtsEnabled => _isTtsEnabled;
  bool get isLoading => _isLoading;
  bool get isPlaying => _videoController?.value.isPlaying ?? false;
  String? get errorMessage => _errorMessage;
  double get videoVolume => _videoVolume;
  double get ttsRate => _ttsRate;
  double get ttsPitch => _ttsPitch;

  Duration get position => _videoController?.value.position ?? Duration.zero;
  Duration get duration => _videoController?.value.duration ?? Duration.zero;

  TtsService get ttsService => _ttsService;

  /// Initialize the provider
  Future<void> initialize() async {
    await _ttsService.initialize();
  }

  /// Load video from file path
  Future<void> loadVideo(String filePath) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Dispose previous controller
      await _videoController?.dispose();

      _videoController = VideoPlayerController.file(File(filePath));
      await _videoController!.initialize();
      _videoController!.setVolume(_videoVolume);

      // Listen to position changes
      _videoController!.addListener(_onVideoUpdate);

      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load video: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load video from URL
  Future<void> loadVideoFromUrl(String url) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _videoController?.dispose();

      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await _videoController!.initialize();
      _videoController!.setVolume(_videoVolume);
      _videoController!.addListener(_onVideoUpdate);

      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load video: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load subtitles from file
  Future<void> loadSubtitles(String filePath) async {
    try {
      _subtitles = await _subtitleService.loadFromFile(filePath);
      _currentSubtitle = null;
      _lastSpokenSubtitle = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load subtitles: $e';
      notifyListeners();
    }
  }

  /// Load subtitles from URL
  Future<void> loadSubtitlesFromUrl(String url) async {
    try {
      _subtitles = await _subtitleService.loadFromUrl(url);
      _currentSubtitle = null;
      _lastSpokenSubtitle = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load subtitles: $e';
      notifyListeners();
    }
  }

  /// Video update callback
  void _onVideoUpdate() {
    if (_videoController == null) return;

    final position = _videoController!.value.position;
    final newSubtitle = _subtitleService.getSubtitleAt(_subtitles, position);

    if (newSubtitle != _currentSubtitle) {
      _currentSubtitle = newSubtitle;
      notifyListeners();

      // Speak new subtitle
      if (_isTtsEnabled &&
          newSubtitle != null &&
          newSubtitle != _lastSpokenSubtitle) {
        _lastSpokenSubtitle = newSubtitle;
        _ttsService.speak(newSubtitle.text);
      }
    }
  }

  /// Play/Pause toggle
  void togglePlayPause() {
    if (_videoController == null) return;

    if (_videoController!.value.isPlaying) {
      _videoController!.pause();
      _ttsService.stop();
    } else {
      _videoController!.play();
    }
    notifyListeners();
  }

  /// Play
  void play() {
    _videoController?.play();
    notifyListeners();
  }

  /// Pause
  void pause() {
    _videoController?.pause();
    _ttsService.stop();
    notifyListeners();
  }

  /// Seek to position
  void seekTo(Duration position) {
    _videoController?.seekTo(position);
    _ttsService.stop();
    _lastSpokenSubtitle = null;
    notifyListeners();
  }

  /// Seek by offset
  void seekBy(Duration offset) {
    if (_videoController == null) return;
    final newPosition = _videoController!.value.position + offset;
    seekTo(newPosition);
  }

  /// Toggle TTS
  void toggleTts() {
    _isTtsEnabled = !_isTtsEnabled;
    if (!_isTtsEnabled) {
      _ttsService.stop();
    }
    notifyListeners();
  }

  /// Set TTS enabled
  void setTtsEnabled(bool enabled) {
    _isTtsEnabled = enabled;
    if (!enabled) {
      _ttsService.stop();
    }
    notifyListeners();
  }

  /// Set video volume
  void setVideoVolume(double volume) {
    _videoVolume = volume.clamp(0.0, 1.0);
    _videoController?.setVolume(_videoVolume);
    notifyListeners();
  }

  /// Set TTS rate
  Future<void> setTtsRate(double rate) async {
    _ttsRate = rate;
    await _ttsService.setRate(rate);
    notifyListeners();
  }

  /// Set TTS pitch
  Future<void> setTtsPitch(double pitch) async {
    _ttsPitch = pitch;
    await _ttsService.setPitch(pitch);
    notifyListeners();
  }

  /// Jump to subtitle
  void jumpToSubtitle(Subtitle subtitle) {
    seekTo(subtitle.start);
  }

  /// Get progress percentage
  double get progress {
    if (duration.inMilliseconds == 0) return 0;
    return position.inMilliseconds / duration.inMilliseconds;
  }

  /// Format duration for display
  String formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _videoController?.removeListener(_onVideoUpdate);
    _videoController?.dispose();
    _ttsService.dispose();
    super.dispose();
  }
}
