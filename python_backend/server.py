"""
Video Subtitle TTS Backend Server
Handles vocal separation, TTS generation, and audio processing
"""

import os
import json
import tempfile
import threading
from pathlib import Path
from flask import Flask, request, jsonify, send_file, Response
from flask_cors import CORS
import pyttsx3
import pysrt
import webvtt
import soundfile as sf
import numpy as np

app = Flask(__name__)
CORS(app)

# Global TTS engine
tts_engine = None
tts_lock = threading.Lock()

# Storage for processed files
UPLOAD_FOLDER = Path(tempfile.gettempdir()) / "subtitle_player"
UPLOAD_FOLDER.mkdir(exist_ok=True)

def get_tts_engine():
    """Get or create TTS engine"""
    global tts_engine
    if tts_engine is None:
        tts_engine = pyttsx3.init()
        # Configure voice properties
        tts_engine.setProperty('rate', 150)  # Speed
        tts_engine.setProperty('volume', 0.9)  # Volume
    return tts_engine


def parse_srt(filepath: str) -> list:
    """Parse SRT subtitle file"""
    subs = pysrt.open(filepath)
    subtitles = []
    for sub in subs:
        subtitles.append({
            'index': sub.index,
            'start': sub.start.ordinal,  # milliseconds
            'end': sub.end.ordinal,
            'text': sub.text.replace('\n', ' ')
        })
    return subtitles


def parse_vtt(filepath: str) -> list:
    """Parse WebVTT subtitle file"""
    subtitles = []
    for idx, caption in enumerate(webvtt.read(filepath)):
        # Convert timestamp to milliseconds
        start_parts = caption.start.split(':')
        end_parts = caption.end.split(':')

        def to_ms(parts):
            if len(parts) == 3:
                h, m, s = parts
            else:
                h, m, s = 0, parts[0], parts[1]
            s, ms = s.split('.') if '.' in str(s) else (s, 0)
            return int(h) * 3600000 + int(m) * 60000 + int(float(s)) * 1000 + int(str(ms).ljust(3, '0')[:3])

        subtitles.append({
            'index': idx + 1,
            'start': to_ms(start_parts),
            'end': to_ms(end_parts),
            'text': caption.text.replace('\n', ' ')
        })
    return subtitles


def generate_tts_audio(text: str, output_path: str, voice_id: str = None) -> bool:
    """Generate TTS audio for given text"""
    try:
        with tts_lock:
            engine = get_tts_engine()

            # Set voice if specified
            if voice_id:
                voices = engine.getProperty('voices')
                for voice in voices:
                    if voice_id in voice.id:
                        engine.setProperty('voice', voice.id)
                        break

            engine.save_to_file(text, output_path)
            engine.runAndWait()
        return True
    except Exception as e:
        print(f"TTS Error: {e}")
        return False


@app.route('/api/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({'status': 'ok', 'service': 'subtitle-tts-backend'})


@app.route('/api/voices', methods=['GET'])
def get_voices():
    """Get available TTS voices"""
    try:
        with tts_lock:
            engine = get_tts_engine()
            voices = engine.getProperty('voices')
            voice_list = [{'id': v.id, 'name': v.name, 'languages': v.languages} for v in voices]
        return jsonify({'voices': voice_list})
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/api/parse-subtitle', methods=['POST'])
def parse_subtitle():
    """Parse uploaded subtitle file"""
    if 'file' not in request.files:
        return jsonify({'error': 'No file provided'}), 400

    file = request.files['file']
    if file.filename == '':
        return jsonify({'error': 'No file selected'}), 400

    # Save file temporarily
    ext = Path(file.filename).suffix.lower()
    temp_path = UPLOAD_FOLDER / f"subtitle_{os.urandom(8).hex()}{ext}"
    file.save(temp_path)

    try:
        if ext == '.srt':
            subtitles = parse_srt(str(temp_path))
        elif ext == '.vtt':
            subtitles = parse_vtt(str(temp_path))
        else:
            return jsonify({'error': 'Unsupported format. Use .srt or .vtt'}), 400

        return jsonify({'subtitles': subtitles, 'count': len(subtitles)})
    except Exception as e:
        return jsonify({'error': str(e)}), 500
    finally:
        temp_path.unlink(missing_ok=True)


@app.route('/api/generate-tts', methods=['POST'])
def generate_tts():
    """Generate TTS audio for a subtitle"""
    data = request.json
    if not data or 'text' not in data:
        return jsonify({'error': 'No text provided'}), 400

    text = data['text']
    voice_id = data.get('voice_id')

    # Generate unique filename
    output_filename = f"tts_{os.urandom(8).hex()}.wav"
    output_path = UPLOAD_FOLDER / output_filename

    if generate_tts_audio(text, str(output_path), voice_id):
        return jsonify({
            'success': True,
            'audio_url': f'/api/audio/{output_filename}'
        })
    else:
        return jsonify({'error': 'TTS generation failed'}), 500


@app.route('/api/generate-tts-batch', methods=['POST'])
def generate_tts_batch():
    """Generate TTS audio for multiple subtitles"""
    data = request.json
    if not data or 'subtitles' not in data:
        return jsonify({'error': 'No subtitles provided'}), 400

    subtitles = data['subtitles']
    voice_id = data.get('voice_id')
    results = []

    for sub in subtitles:
        output_filename = f"tts_{sub['index']}_{os.urandom(4).hex()}.wav"
        output_path = UPLOAD_FOLDER / output_filename

        if generate_tts_audio(sub['text'], str(output_path), voice_id):
            results.append({
                'index': sub['index'],
                'start': sub['start'],
                'end': sub['end'],
                'audio_url': f'/api/audio/{output_filename}'
            })

    return jsonify({'success': True, 'audio_files': results})


@app.route('/api/audio/<filename>', methods=['GET'])
def serve_audio(filename):
    """Serve generated audio file"""
    filepath = UPLOAD_FOLDER / filename
    if filepath.exists():
        return send_file(filepath, mimetype='audio/wav')
    return jsonify({'error': 'File not found'}), 404


@app.route('/api/tts-settings', methods=['POST'])
def update_tts_settings():
    """Update TTS engine settings"""
    data = request.json
    try:
        with tts_lock:
            engine = get_tts_engine()

            if 'rate' in data:
                engine.setProperty('rate', data['rate'])
            if 'volume' in data:
                engine.setProperty('volume', data['volume'])
            if 'voice_id' in data:
                engine.setProperty('voice', data['voice_id'])

        return jsonify({'success': True})
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/api/separate-audio', methods=['POST'])
def separate_audio():
    """
    Separate vocals from background audio using Demucs
    This is an optional advanced feature - requires more setup
    """
    if 'file' not in request.files:
        return jsonify({'error': 'No audio file provided'}), 400

    file = request.files['file']

    try:
        # Import demucs only when needed (heavy dependency)
        import demucs.separate
        import torchaudio

        # Save uploaded file
        input_path = UPLOAD_FOLDER / f"input_{os.urandom(8).hex()}.wav"
        file.save(input_path)

        # Run demucs separation
        output_dir = UPLOAD_FOLDER / f"separated_{os.urandom(8).hex()}"
        output_dir.mkdir(exist_ok=True)

        # This will separate into: vocals, drums, bass, other
        demucs.separate.main([
            "--two-stems", "vocals",
            "-o", str(output_dir),
            str(input_path)
        ])

        # Find the output files
        model_output = list(output_dir.glob("**/no_vocals.wav"))

        if model_output:
            return jsonify({
                'success': True,
                'background_audio': f'/api/audio/{model_output[0].name}'
            })
        else:
            return jsonify({'error': 'Separation failed'}), 500

    except ImportError:
        return jsonify({
            'error': 'Demucs not installed. Run: pip install demucs',
            'fallback': 'Use original audio with reduced vocal frequencies'
        }), 501
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/api/speak-now', methods=['POST'])
def speak_now():
    """Immediate TTS playback (for testing)"""
    data = request.json
    if not data or 'text' not in data:
        return jsonify({'error': 'No text provided'}), 400

    try:
        with tts_lock:
            engine = get_tts_engine()
            engine.say(data['text'])
            engine.runAndWait()
        return jsonify({'success': True})
    except Exception as e:
        return jsonify({'error': str(e)}), 500


def cleanup_old_files():
    """Clean up old temporary files"""
    import time
    current_time = time.time()
    for file in UPLOAD_FOLDER.glob("*"):
        if file.is_file():
            file_age = current_time - file.stat().st_mtime
            if file_age > 3600:  # 1 hour
                file.unlink(missing_ok=True)


if __name__ == '__main__':
    print("🎬 Subtitle TTS Backend Server")
    print(f"📁 Temp folder: {UPLOAD_FOLDER}")
    print("🚀 Starting server on http://localhost:5000")

    # Cleanup old files on startup
    cleanup_old_files()

    app.run(host='0.0.0.0', port=5000, debug=True)
