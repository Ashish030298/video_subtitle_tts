import 'package:flutter/material.dart';
import '../models/subtitle.dart';

/// Widget to display current subtitle text
class SubtitleDisplay extends StatelessWidget {
  final Subtitle? subtitle;
  final double fontSize;
  final Color textColor;
  final Color backgroundColor;
  final bool showBackground;

  const SubtitleDisplay({
    super.key,
    this.subtitle,
    this.fontSize = 18,
    this.textColor = Colors.white,
    this.backgroundColor = Colors.black54,
    this.showBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    if (subtitle == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: showBackground ? backgroundColor : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        subtitle!.text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: fontSize,
          color: textColor,
          fontWeight: FontWeight.w500,
          shadows: showBackground
              ? null
              : [
                  const Shadow(
                    offset: Offset(1, 1),
                    blurRadius: 3,
                    color: Colors.black,
                  ),
                ],
        ),
      ),
    );
  }
}

/// Widget to display subtitle list
class SubtitleList extends StatelessWidget {
  final List<Subtitle> subtitles;
  final Subtitle? currentSubtitle;
  final void Function(Subtitle)? onSubtitleTap;
  final ScrollController? scrollController;

  const SubtitleList({
    super.key,
    required this.subtitles,
    this.currentSubtitle,
    this.onSubtitleTap,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    if (subtitles.isEmpty) {
      return const Center(
        child: Text(
          'No subtitles loaded',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      controller: scrollController,
      itemCount: subtitles.length,
      itemBuilder: (context, index) {
        final subtitle = subtitles[index];
        final isActive = subtitle == currentSubtitle;

        return ListTile(
          dense: true,
          selected: isActive,
          selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.2),
          leading: Text(
            _formatTime(subtitle.start),
            style: TextStyle(
              fontSize: 12,
              color: isActive ? Theme.of(context).primaryColor : Colors.grey,
              fontFamily: 'monospace',
            ),
          ),
          title: Text(
            subtitle.text,
            style: TextStyle(
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive ? Theme.of(context).primaryColor : null,
            ),
          ),
          onTap: () => onSubtitleTap?.call(subtitle),
        );
      },
    );
  }

  String _formatTime(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
