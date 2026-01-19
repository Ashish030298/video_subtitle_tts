/// Subtitle model representing a single subtitle entry
class Subtitle {
  final int index;
  final Duration start;
  final Duration end;
  final String text;
  String? audioUrl;

  Subtitle({
    required this.index,
    required this.start,
    required this.end,
    required this.text,
    this.audioUrl,
  });

  factory Subtitle.fromJson(Map<String, dynamic> json) {
    return Subtitle(
      index: json['index'] ?? 0,
      start: Duration(milliseconds: json['start'] ?? 0),
      end: Duration(milliseconds: json['end'] ?? 0),
      text: json['text'] ?? '',
      audioUrl: json['audio_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'index': index,
      'start': start.inMilliseconds,
      'end': end.inMilliseconds,
      'text': text,
    };
  }

  bool isActiveAt(Duration position) {
    return position >= start && position <= end;
  }

  @override
  String toString() => 'Subtitle($index: $text @ ${start.inSeconds}s)';
}

/// Parse SRT format subtitles
List<Subtitle> parseSrt(String content) {
  final subtitles = <Subtitle>[];
  final blocks = content.trim().split(RegExp(r'\n\s*\n'));

  for (final block in blocks) {
    final lines = block.trim().split('\n');
    if (lines.length < 3) continue;

    final index = int.tryParse(lines[0].trim()) ?? subtitles.length + 1;
    final timeLine = lines[1];
    final timeMatch = RegExp(
      r'(\d{2}):(\d{2}):(\d{2})[,.](\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2})[,.](\d{3})',
    ).firstMatch(timeLine);

    if (timeMatch == null) continue;

    final startMs = _parseTime(
      int.parse(timeMatch.group(1)!),
      int.parse(timeMatch.group(2)!),
      int.parse(timeMatch.group(3)!),
      int.parse(timeMatch.group(4)!),
    );

    final endMs = _parseTime(
      int.parse(timeMatch.group(5)!),
      int.parse(timeMatch.group(6)!),
      int.parse(timeMatch.group(7)!),
      int.parse(timeMatch.group(8)!),
    );

    final text = lines.sublist(2).join(' ').replaceAll(RegExp(r'<[^>]*>'), '');

    subtitles.add(Subtitle(
      index: index,
      start: Duration(milliseconds: startMs),
      end: Duration(milliseconds: endMs),
      text: text.trim(),
    ));
  }

  return subtitles;
}

/// Parse VTT format subtitles
List<Subtitle> parseVtt(String content) {
  final subtitles = <Subtitle>[];
  final lines = content.split('\n');

  int index = 0;
  int i = 0;

  // Skip header
  while (i < lines.length && !lines[i].contains('-->')) {
    i++;
  }

  while (i < lines.length) {
    final line = lines[i].trim();

    if (line.contains('-->')) {
      final timeMatch = RegExp(
        r'(\d{2}):(\d{2}):(\d{2})[.](\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2})[.](\d{3})',
      ).firstMatch(line);

      // Also try mm:ss.mmm format
      final shortTimeMatch = RegExp(
        r'(\d{2}):(\d{2})[.](\d{3})\s*-->\s*(\d{2}):(\d{2})[.](\d{3})',
      ).firstMatch(line);

      Duration start, end;

      if (timeMatch != null) {
        start = Duration(
          milliseconds: _parseTime(
            int.parse(timeMatch.group(1)!),
            int.parse(timeMatch.group(2)!),
            int.parse(timeMatch.group(3)!),
            int.parse(timeMatch.group(4)!),
          ),
        );
        end = Duration(
          milliseconds: _parseTime(
            int.parse(timeMatch.group(5)!),
            int.parse(timeMatch.group(6)!),
            int.parse(timeMatch.group(7)!),
            int.parse(timeMatch.group(8)!),
          ),
        );
      } else if (shortTimeMatch != null) {
        start = Duration(
          milliseconds: _parseTime(
            0,
            int.parse(shortTimeMatch.group(1)!),
            int.parse(shortTimeMatch.group(2)!),
            int.parse(shortTimeMatch.group(3)!),
          ),
        );
        end = Duration(
          milliseconds: _parseTime(
            0,
            int.parse(shortTimeMatch.group(4)!),
            int.parse(shortTimeMatch.group(5)!),
            int.parse(shortTimeMatch.group(6)!),
          ),
        );
      } else {
        i++;
        continue;
      }

      // Collect text lines
      final textLines = <String>[];
      i++;
      while (i < lines.length && lines[i].trim().isNotEmpty && !lines[i].contains('-->')) {
        textLines.add(lines[i].trim());
        i++;
      }

      if (textLines.isNotEmpty) {
        index++;
        subtitles.add(Subtitle(
          index: index,
          start: start,
          end: end,
          text: textLines.join(' ').replaceAll(RegExp(r'<[^>]*>'), ''),
        ));
      }
    } else {
      i++;
    }
  }

  return subtitles;
}

int _parseTime(int hours, int minutes, int seconds, int milliseconds) {
  return hours * 3600000 + minutes * 60000 + seconds * 1000 + milliseconds;
}
