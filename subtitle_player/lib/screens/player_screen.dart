import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/player_provider.dart';
import '../widgets/subtitle_display.dart';
import '../widgets/video_controls.dart';

/// Main video player screen
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  bool _showControls = true;
  bool _showSettings = false;
  bool _showSubtitleList = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Subtitle TTS Player'),
        backgroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.video_file),
            onPressed: _pickVideoFile,
            tooltip: 'Load Video',
          ),
          IconButton(
            icon: const Icon(Icons.subtitles),
            onPressed: _pickSubtitleFile,
            tooltip: 'Load Subtitles',
          ),
          IconButton(
            icon: Icon(_showSettings ? Icons.settings : Icons.settings_outlined),
            onPressed: () => setState(() => _showSettings = !_showSettings),
            tooltip: 'TTS Settings',
          ),
          IconButton(
            icon: Icon(_showSubtitleList ? Icons.list : Icons.list_outlined),
            onPressed: () => setState(() => _showSubtitleList = !_showSubtitleList),
            tooltip: 'Subtitle List',
          ),
        ],
      ),
      body: Consumer<PlayerProvider>(
        builder: (context, player, child) {
          return Row(
            children: [
              // Main video area
              Expanded(
                flex: _showSubtitleList ? 2 : 1,
                child: Column(
                  children: [
                    // Video player
                    Expanded(
                      child: _buildVideoArea(player),
                    ),
                    // Settings panel
                    if (_showSettings) const TtsSettingsPanel(),
                  ],
                ),
              ),
              // Subtitle list sidebar
              if (_showSubtitleList)
                SizedBox(
                  width: 300,
                  child: Container(
                    color: Colors.grey[900],
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          color: Colors.grey[850],
                          child: Row(
                            children: [
                              const Icon(Icons.subtitles, color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                'Subtitles (${player.subtitles.length})',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SubtitleList(
                            subtitles: player.subtitles,
                            currentSubtitle: player.currentSubtitle,
                            onSubtitleTap: (sub) => player.jumpToSubtitle(sub),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVideoArea(PlayerProvider player) {
    if (player.isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Loading video...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    if (player.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              player.errorMessage!,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _pickVideoFile,
              child: const Text('Try Another Video'),
            ),
          ],
        ),
      );
    }

    if (!player.isInitialized || player.videoController == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.movie_creation_outlined, color: Colors.white54, size: 64),
            const SizedBox(height: 24),
            const Text(
              'No video loaded',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'Load a video and subtitle file to start',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.video_file),
                  label: const Text('Load Video'),
                  onPressed: _pickVideoFile,
                ),
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.subtitles),
                  label: const Text('Load Subtitles'),
                  onPressed: _pickSubtitleFile,
                ),
              ],
            ),
            const SizedBox(height: 32),
            const Text(
              'Or load from URL:',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 400,
              child: _UrlInputField(
                hintText: 'Enter video URL',
                onSubmit: (url) => player.loadVideoFromUrl(url),
              ),
            ),
          ],
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _showControls = true),
      onExit: (_) => setState(() => _showControls = false),
      child: GestureDetector(
        onTap: player.togglePlayPause,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Video
            Center(
              child: AspectRatio(
                aspectRatio: player.videoController!.value.aspectRatio,
                child: VideoPlayer(player.videoController!),
              ),
            ),
            // Subtitle overlay
            Positioned(
              bottom: 80,
              left: 16,
              right: 16,
              child: SubtitleDisplay(
                subtitle: player.currentSubtitle,
                fontSize: 20,
              ),
            ),
            // TTS indicator
            if (player.isTtsEnabled && player.currentSubtitle != null)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.record_voice_over, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'TTS',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            // Controls overlay
            if (_showControls)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: const VideoControls(),
              ),
            // Play button overlay when paused
            if (!player.isPlaying)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black26,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 64,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickVideoFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final path = result.files.first.path;
      if (path != null && mounted) {
        context.read<PlayerProvider>().loadVideo(path);
      }
    }
  }

  Future<void> _pickSubtitleFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['srt', 'vtt'],
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final path = result.files.first.path;
      if (path != null && mounted) {
        context.read<PlayerProvider>().loadSubtitles(path);
      }
    }
  }
}

/// URL input field widget
class _UrlInputField extends StatefulWidget {
  final String hintText;
  final Function(String) onSubmit;

  const _UrlInputField({
    required this.hintText,
    required this.onSubmit,
  });

  @override
  State<_UrlInputField> createState() => _UrlInputFieldState();
}

class _UrlInputFieldState extends State<_UrlInputField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white12,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: const Icon(Icons.play_arrow, color: Colors.white),
          onPressed: () {
            if (_controller.text.isNotEmpty) {
              widget.onSubmit(_controller.text);
            }
          },
        ),
      ),
      onSubmitted: (value) {
        if (value.isNotEmpty) {
          widget.onSubmit(value);
        }
      },
    );
  }
}
