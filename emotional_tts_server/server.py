import torch
import numpy as np
from flask import Flask, request, send_file, jsonify
from flask_cors import CORS
import tempfile
import os

# CRITICAL: Patch torch.load BEFORE importing bark
original_torch_load = torch.load

def patched_torch_load(f, map_location=None, pickle_module=None, **kwargs):
    """Force weights_only=False for all torch.load calls"""
    kwargs['weights_only'] = False
    return original_torch_load(f, map_location=map_location, pickle_module=pickle_module, **kwargs)

# Replace torch.load globally
torch.load = patched_torch_load

app = Flask(__name__)
CORS(app)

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
        "service": "Emotional TTS Server"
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
        
        voices = {
            "male_1": "v2/en_speaker_6",
            "male_2": "v2/en_speaker_9", 
            "female_1": "v2/en_speaker_0",
            "female_2": "v2/en_speaker_1",
            "female_3": "v2/en_speaker_2"
        }
        
        if emotion and emotion != 'neutral':
            formatted_text = f"[{emotion}] {text}"
        else:
            formatted_text = text
        
        print(f"Generating: {formatted_text}")
        
        voice_preset = voices.get(voice, voices["female_1"])
        audio_array = generate_audio(formatted_text, history_prompt=voice_preset)
        
        with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp_file:
            write_wav(tmp_file.name, SAMPLE_RATE, audio_array)
            return send_file(tmp_file.name, mimetype='audio/wav')
            
    except Exception as e:
        print(f"Error: {str(e)}")
        import traceback
        traceback.print_exc()
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8000))
    print(f"Starting Emotional TTS Server on port {port}...")
    app.run(host='0.0.0.0', port=port, debug=False)