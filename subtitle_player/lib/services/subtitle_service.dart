import 'dart:io';
import 'package:dio/dio.dart';
import '../models/subtitle.dart';

/// Service for loading and managing subtitles
class SubtitleService {
  final Dio _dio = Dio();
  String serverUrl = 'http://localhost:5000';

  /// Load subtitles from file
  Future<List<Subtitle>> loadFromFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Subtitle file not found: $filePath');
    }

    final content = await file.readAsString();
    final extension = filePath.toLowerCase();

    if (extension.endsWith('.srt')) {
      return parseSrt(content);
    } else if (extension.endsWith('.vtt')) {
      return parseVtt(content);
    } else {
      throw Exception('Unsupported subtitle format. Use .srt or .vtt');
    }
  }

  /// Load subtitles from URL
  Future<List<Subtitle>> loadFromUrl(String url) async {
    try {
      final response = await _dio.get(url);
      final content = response.data as String;

      if (url.toLowerCase().endsWith('.srt')) {
        return parseSrt(content);
      } else if (url.toLowerCase().endsWith('.vtt')) {
        return parseVtt(content);
      } else {
        // Try SRT first, then VTT
        try {
          return parseSrt(content);
        } catch (_) {
          return parseVtt(content);
        }
      }
    } catch (e) {
      throw Exception('Failed to load subtitles from URL: $e');
    }
  }

  /// Parse subtitles via server
  Future<List<Subtitle>> parseViaServer(String filePath) async {
    try {
      final file = File(filePath);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: file.uri.pathSegments.last),
      });

      final response = await _dio.post(
        '$serverUrl/api/parse-subtitle',
        data: formData,
      );

      if (response.statusCode == 200) {
        final subtitlesJson = response.data['subtitles'] as List;
        return subtitlesJson.map((json) => Subtitle.fromJson(json)).toList();
      }
    } catch (e) {
      print('Server parsing failed, using local parser: $e');
    }

    // Fallback to local parsing
    return loadFromFile(filePath);
  }

  /// Find subtitle at given position
  Subtitle? getSubtitleAt(List<Subtitle> subtitles, Duration position) {
    for (final sub in subtitles) {
      if (sub.isActiveAt(position)) {
        return sub;
      }
    }
    return null;
  }

  /// Get next subtitle after position
  Subtitle? getNextSubtitle(List<Subtitle> subtitles, Duration position) {
    for (final sub in subtitles) {
      if (sub.start > position) {
        return sub;
      }
    }
    return null;
  }

  /// Search subtitles by text
  List<Subtitle> search(List<Subtitle> subtitles, String query) {
    final lowerQuery = query.toLowerCase();
    return subtitles.where((s) => s.text.toLowerCase().contains(lowerQuery)).toList();
  }
}
