import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';

class EmotionalTtsService {
  static const String _baseUrl = 'http://localhost:8000';
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  // Available emotions
  static const List<String> emotions = [
    'neutral',
    'happy',
    'excited', 
    'sad',
    'angry',
    'whisper',
    'shouting',
    'laughing',
    'surprised',
    'calm',
    'dramatic'
  ];
  
  // Available voices
  static const List<String> voices = [
    'male_1',
    'male_2',
    'female_1', 
    'female_2',
    'female_3'
  ];
  
  Future<bool> isServerRunning() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/health'));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  
  Future<String?> generateSpeech({
    required String text,
    String emotion = 'neutral',
    String voice = 'female_1',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text': text,
          'emotion': emotion, 
          'voice': voice,
        }),
      );
      
      if (response.statusCode == 200) {
        // Save audio file
        final directory = await getTemporaryDirectory();
        final fileName = 'emotional_speech_${DateTime.now().millisecondsSinceEpoch}.wav';
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);
        return file.path;
      } else {
        print('Error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error generating speech: $e');
      return null;
    }
  }
  
  Future<void> playAudioFile(String filePath) async {
    await _audioPlayer.play(DeviceFileSource(filePath));
  }
  
  Future<void> generateAndPlay({
    required String text,
    String emotion = 'neutral', 
    String voice = 'female_1',
  }) async {
    final filePath = await generateSpeech(
      text: text,
      emotion: emotion,
      voice: voice,
    );
    
    if (filePath != null) {
      await playAudioFile(filePath);
    }
  }
  
  void dispose() {
    _audioPlayer.dispose();
  }
}