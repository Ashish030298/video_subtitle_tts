# Video Subtitle TTS Player

A Flutter application that plays videos with subtitle-to-speech functionality. The app reads subtitles aloud using Text-to-Speech while playing the original video with reduced volume for background audio.

## Features

- **Video playback** with standard controls (play, pause, seek)
- **Subtitle parsing** for SRT and VTT formats
- **Text-to-Speech** reads subtitles in real-time synchronized with video
- **Adjustable settings** for TTS speed, pitch, and video volume
- **Subtitle list** view with click-to-seek functionality
- **Local and URL** video/subtitle loading
- **Optional Python backend** for advanced audio processing

## Project Structure

```
video_subtitle_tts/
├── subtitle_player/          # Flutter app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── models/
│   │   │   └── subtitle.dart
│   │   ├── providers/
│   │   │   └── player_provider.dart
│   │   ├── screens/
│   │   │   └── player_screen.dart
│   │   ├── services/
│   │   │   ├── subtitle_service.dart
│   │   │   └── tts_service.dart
│   │   └── widgets/
│   │       ├── subtitle_display.dart
│   │       └── video_controls.dart
│   └── pubspec.yaml
│
└── python_backend/           # Optional Python server
    ├── requirements.txt
    └── server.py
```

## Setup Instructions

### Flutter App (macOS/Windows/Web)

1. **Prerequisites**
   - Flutter SDK (3.x or higher)
   - macOS: Xcode with command line tools
   - Windows: Visual Studio with C++ desktop development
   - Web: Chrome browser

2. **Install dependencies**
   ```bash
   cd video_subtitle_tts/subtitle_player
   flutter pub get
   ```

3. **Run on macOS**
   ```bash
   flutter run -d macos
   ```

4. **Run on Windows**
   ```bash
   flutter run -d windows
   ```

5. **Run on Web**
   ```bash
   flutter run -d chrome
   ```

### Python Backend (Optional)

The Python backend provides advanced features like batch TTS generation and vocal separation.

1. **Create virtual environment**
   ```bash
   cd video_subtitle_tts/python_backend
   python -m venv venv

   # Windows
   venv\Scripts\activate

   # macOS/Linux
   source venv/bin/activate
   ```

2. **Install dependencies**
   ```bash
   pip install flask flask-cors pyttsx3 pysrt webvtt-py

   # Optional: For vocal separation (requires more setup)
   # pip install demucs torch torchaudio
   ```

3. **Run the server**
   ```bash
   python server.py
   ```
   Server runs at `http://localhost:5000`

## Usage

1. **Load a video**: Click the video icon in the toolbar or drag-drop a video file
2. **Load subtitles**: Click the subtitles icon and select an SRT or VTT file
3. **Play**: Click the play button or tap the video
4. **Adjust TTS**: Click the settings icon to adjust speech rate, pitch, and video volume
5. **Toggle TTS**: Use the microphone icon to enable/disable subtitle speech

## Supported Formats

| Type | Formats |
|------|---------|
| Video | MP4, MKV, AVI, MOV, WebM |
| Subtitles | SRT, VTT (WebVTT) |

## API Endpoints (Python Backend)

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/api/health` | GET | Health check |
| `/api/voices` | GET | Get available TTS voices |
| `/api/parse-subtitle` | POST | Parse subtitle file |
| `/api/generate-tts` | POST | Generate TTS for text |
| `/api/generate-tts-batch` | POST | Batch generate TTS |
| `/api/speak-now` | POST | Immediate TTS playback |
| `/api/separate-audio` | POST | Vocal separation (requires Demucs) |

## Configuration

### TTS Settings

- **Speed**: 0.1 (slow) to 1.0 (fast)
- **Pitch**: 0.5 (low) to 2.0 (high)
- **Video Volume**: 0.0 (mute) to 1.0 (full)

Recommended settings for subtitle reading:
- Video Volume: 0.2-0.4
- TTS Speed: 0.4-0.6

## Troubleshooting

### macOS TTS not working
- Ensure System Settings > Accessibility > Spoken Content is configured
- Check available voices in System Settings > Accessibility > Spoken Content > System Voice

### Windows TTS not working
- Ensure Windows Speech Platform is installed
- Check Control Panel > Speech Recognition > Text to Speech

### Video not playing on macOS
- Ensure the app has proper entitlements for file access
- Try converting video to MP4 with H.264 codec

### Video not playing on Windows
- Install required codecs (K-Lite Codec Pack for Windows)
- Try converting video to MP4 with H.264 codec

### Flutter build errors
```bash
flutter clean
flutter pub get
flutter run
```

## License

MIT License
