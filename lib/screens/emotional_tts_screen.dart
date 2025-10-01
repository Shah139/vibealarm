import 'package:flutter/material.dart';
import '../services/emotional_tts_service.dart';
import '../models/audio_file.dart';

class EmotionalTtsScreen extends StatefulWidget {
  @override
  _EmotionalTtsScreenState createState() => _EmotionalTtsScreenState();
}

class _EmotionalTtsScreenState extends State<EmotionalTtsScreen> {
  final EmotionalTtsService _ttsService = EmotionalTtsService();
  final TextEditingController _textController = TextEditingController();
  
  String _selectedEmotion = 'happy';
  String _selectedVoice = 'female_1';
  bool _isGenerating = false;
  bool _serverRunning = false;
  
  @override
  void initState() {
    super.initState();
    _checkServer();
  }
  
  Future<void> _checkServer() async {
    final running = await _ttsService.isServerRunning();
    setState(() => _serverRunning = running);
  }
  
  Future<void> _generateSpeech() async {
    if (_textController.text.isEmpty) return;
    
    setState(() => _isGenerating = true);
    
    final AudioFile? saved = await _ttsService.generateAndPlay(
      text: _textController.text,
      emotion: _selectedEmotion,
      voice: _selectedVoice,
    );
    if (mounted) {
      setState(() => _isGenerating = false);
      if (saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to library: ${saved.name ?? 'Emotional TTS'}'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to generate speech'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Emotional TTS'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Server status
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _serverRunning ? Colors.green[100] : Colors.red[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    _serverRunning ? Icons.check_circle : Icons.error,
                    color: _serverRunning ? Colors.green : Colors.red,
                  ),
                  SizedBox(width: 8),
                  Text(
                    _serverRunning ? 'Server Running' : 'Server Offline',
                    style: TextStyle(
                      color: _serverRunning ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Spacer(),
                  IconButton(
                    icon: Icon(Icons.refresh),
                    onPressed: _checkServer,
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 20),
            
            // Text input
            TextField(
              controller: _textController,
              decoration: InputDecoration(
                labelText: 'Enter text to speak',
                border: OutlineInputBorder(),
                hintText: 'Hello, how are you today?',
              ),
              maxLines: 3,
            ),
            
            SizedBox(height: 16),
            
            // Emotion selection
            DropdownButtonFormField<String>(
              value: _selectedEmotion,
              decoration: InputDecoration(
                labelText: 'Emotion',
                border: OutlineInputBorder(),
              ),
              items: EmotionalTtsService.emotions
                  .map((emotion) => DropdownMenuItem(
                        value: emotion,
                        child: Text(emotion.toUpperCase()),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _selectedEmotion = value!),
            ),
            
            SizedBox(height: 16),
            
            // Voice selection
            DropdownButtonFormField<String>(
              value: _selectedVoice,
              decoration: InputDecoration(
                labelText: 'Voice',
                border: OutlineInputBorder(),
              ),
              items: EmotionalTtsService.voices
                  .map((voice) => DropdownMenuItem(
                        value: voice,
                        child: Text(voice.toUpperCase()),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _selectedVoice = value!),
            ),
            
            SizedBox(height: 24),
            
            // Generate button
            ElevatedButton(
              onPressed: _serverRunning && !_isGenerating ? _generateSpeech : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isGenerating
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                        SizedBox(width: 12),
                        Text('Generating...', style: TextStyle(color: Colors.white)),
                      ],
                    )
                  : Text(
                      'Generate Speech',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _ttsService.dispose();
    super.dispose();
  }
}