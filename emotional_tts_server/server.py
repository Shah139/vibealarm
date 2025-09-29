import torch
import numpy as np
from flask import Flask, request, send_file, jsonify
from flask_cors import CORS
import tempfile
import os

# Fix PyTorch compatibility
torch.serialization.add_safe_globals([
    np.core.multiarray.scalar,
    np.ndarray,
    np.dtype,
    np.float32,
    np.int64,
    np.bool_
])

app = Flask(__name__)
CORS(app)

# Global variables
models_loaded = False

def load_models():
    global models_loaded
    if not models_loaded:
        from bark import preload_models
        print("Loading Bark models...")
        preload_models()
        models_loaded = True
        print("Models loaded successfully!")

@app.route('/', methods=['GET'])
def home():
    return jsonify({
        "status": "online",
        "service": "Emotional TTS Server",
        "endpoints": {
            "health": "/health",
            "generate": "/generate (POST)"
        }
    })

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({"status": "running", "models_loaded": models_loaded})

@app.route('/generate', methods=['POST'])
def generate_emotional_speech():
    try:
        load_models()
        
        from bark import generate_audio, SAMPLE_RATE
        from scipy.io.wavfile import write as write_wav
        
        data = request.json
        text = data.get('text', '')
        emotion = data.get('emotion', '')
        voice = data.get('voice', 'female_1')
        
        if not text:
            return jsonify({"error": "No text provided"}), 400
        
        # Voice presets
        voices = {
            "male_1": "v2/en_speaker_6",
            "male_2": "v2/en_speaker_9", 
            "female_1": "v2/en_speaker_0",
            "female_2": "v2/en_speaker_1",
            "female_3": "v2/en_speaker_2"
        }
        
        # Apply emotion
        if emotion and emotion != 'neutral':
            formatted_text = f"[{emotion}] {text}"
        else:
            formatted_text = text
        
        # Generate audio
        voice_preset = voices.get(voice, voices["female_1"])
        audio_array = generate_audio(formatted_text, history_prompt=voice_preset)
        
        # Save to temporary file
        with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp_file:
            write_wav(tmp_file.name, SAMPLE_RATE, audio_array)
            return send_file(tmp_file.name, mimetype='audio/wav')
            
    except Exception as e:
        print(f"Error: {str(e)}")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    # Railway provides PORT environment variable
    port = int(os.environ.get('PORT', 8000))
    print(f"Starting Emotional TTS Server on port {port}...")
    app.run(host='0.0.0.0', port=port, debug=False)