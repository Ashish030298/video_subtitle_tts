import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';

/// Custom video controls widget
class VideoControls extends StatelessWidget {
  const VideoControls({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, child) {
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.7),
              ],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress bar
              _buildProgressBar(context, player),
              const SizedBox(height: 8),
              // Control buttons
              _buildControlButtons(context, player),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(BuildContext context, PlayerProvider player) {
    return Row(
      children: [
        Text(
          player.formatDuration(player.position),
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              value: player.progress.clamp(0.0, 1.0),
              onChanged: (value) {
                final newPosition = Duration(
                  milliseconds: (value * player.duration.inMilliseconds).toInt(),
                );
                player.seekTo(newPosition);
              },
              activeColor: Theme.of(context).primaryColor,
              inactiveColor: Colors.white38,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          player.formatDuration(player.duration),
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildControlButtons(BuildContext context, PlayerProvider player) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Rewind 10s
        IconButton(
          icon: const Icon(Icons.replay_10, color: Colors.white),
          onPressed: () => player.seekBy(const Duration(seconds: -10)),
          tooltip: 'Rewind 10 seconds',
        ),

        // Play/Pause
        IconButton(
          icon: Icon(
            player.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
            color: Colors.white,
            size: 48,
          ),
          onPressed: player.togglePlayPause,
          tooltip: player.isPlaying ? 'Pause' : 'Play',
        ),

        // Forward 10s
        IconButton(
          icon: const Icon(Icons.forward_10, color: Colors.white),
          onPressed: () => player.seekBy(const Duration(seconds: 10)),
          tooltip: 'Forward 10 seconds',
        ),

        // TTS Toggle
        IconButton(
          icon: Icon(
            player.isTtsEnabled ? Icons.record_voice_over : Icons.voice_over_off,
            color: player.isTtsEnabled ? Theme.of(context).primaryColor : Colors.white,
          ),
          onPressed: player.toggleTts,
          tooltip: player.isTtsEnabled ? 'Disable TTS' : 'Enable TTS',
        ),

        // Volume
        _buildVolumeControl(context, player),
      ],
    );
  }

  Widget _buildVolumeControl(BuildContext context, PlayerProvider player) {
    return PopupMenuButton<double>(
      icon: Icon(
        player.videoVolume > 0.5
            ? Icons.volume_up
            : player.videoVolume > 0
                ? Icons.volume_down
                : Icons.volume_off,
        color: Colors.white,
      ),
      tooltip: 'Video volume',
      onSelected: player.setVideoVolume,
      itemBuilder: (context) => [
        _buildVolumeItem('Mute', 0.0, player.videoVolume),
        _buildVolumeItem('25%', 0.25, player.videoVolume),
        _buildVolumeItem('50%', 0.5, player.videoVolume),
        _buildVolumeItem('75%', 0.75, player.videoVolume),
        _buildVolumeItem('100%', 1.0, player.videoVolume),
      ],
    );
  }

  PopupMenuItem<double> _buildVolumeItem(String label, double value, double current) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          if ((current - value).abs() < 0.01)
            const Icon(Icons.check, size: 18)
          else
            const SizedBox(width: 18),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}

/// TTS Settings Panel
class TtsSettingsPanel extends StatelessWidget {
  const TtsSettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.record_voice_over),
                    const SizedBox(width: 8),
                    const Text(
                      'Text-to-Speech Settings',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Switch(
                      value: player.isTtsEnabled,
                      onChanged: player.setTtsEnabled,
                    ),
                  ],
                ),
                const Divider(),
                // Speech Rate
                _buildSliderRow(
                  context,
                  icon: Icons.speed,
                  label: 'Speed',
                  value: player.ttsRate,
                  min: 0.1,
                  max: 1.0,
                  onChanged: player.setTtsRate,
                ),
                // Pitch
                _buildSliderRow(
                  context,
                  icon: Icons.tune,
                  label: 'Pitch',
                  value: player.ttsPitch,
                  min: 0.5,
                  max: 2.0,
                  onChanged: player.setTtsPitch,
                ),
                // Video Volume
                _buildSliderRow(
                  context,
                  icon: Icons.movie,
                  label: 'Video Vol',
                  value: player.videoVolume,
                  min: 0.0,
                  max: 1.0,
                  onChanged: (v) => player.setVideoVolume(v),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSliderRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required double value,
    required double min,
    required double max,
    required Function(double) onChanged,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        SizedBox(
          width: 70,
          child: Text(label),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            value.toStringAsFixed(1),
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}
