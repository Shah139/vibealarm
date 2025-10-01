import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'package:path/path.dart' as path;
import '../models/audio_file.dart';
import 'database_helper.dart';

class EmotionalTtsService {
  static const String _baseUrl = 'https://0555c97c5547.ngrok-free.app';
  final AudioPlayer _audioPlayer = AudioPlayer();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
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
      print('Checking server at: $_baseUrl/health');
      final response = await http.get(Uri.parse('$_baseUrl/health'));
      print('Server health response: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      print('Server health check failed: $e');
      return false;
    }
  }
  
  Future<String?> generateSpeech({
    required String text,
    String emotion = 'neutral',
    String voice = 'female_1',
  }) async {
    try {
      print('=== Starting Speech Generation ===');
      print('URL: $_baseUrl/generate');
      print('Text: $text');
      print('Emotion: $emotion');
      print('Voice: $voice');
      
      final requestBody = {
        'text': text,
        'emotion': emotion, 
        'voice': voice,
      };
      
      print('Request body: ${jsonEncode(requestBody)}');
      
      final response = await http.post(
        Uri.parse('$_baseUrl/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(
        Duration(minutes: 10), // Allow time for model download
        onTimeout: () {
          throw Exception('Request timed out after 10 minutes');
        },
      );
      
      print('Response status code: ${response.statusCode}');
      print('Response content length: ${response.bodyBytes.length} bytes');
      
      if (response.statusCode == 200) {
        // Save audio to a temporary file first
        final tempDir = await getTemporaryDirectory();
        final tempFileName = 'emotional_speech_${DateTime.now().millisecondsSinceEpoch}.wav';
        final tempPath = path.join(tempDir.path, tempFileName);
        final tempFile = File(tempPath);
        await tempFile.writeAsBytes(response.bodyBytes);
        print('Temp audio saved to: $tempPath');
        return tempPath;
      } else {
        print('Error response body: ${response.body}');
        return null;
      }
    } catch (e) {
      print('ERROR generating speech: $e');
      return null;
    }
  }
  
  Future<AudioFile?> _persistGeneratedAudio({
    required String tempFilePath,
    required String text,
    required String emotion,
    required String voice,
  }) async {
    try {
      // Ensure destination directory
      final appDir = await getApplicationDocumentsDirectory();
      final audioDir = Directory(path.join(appDir.path, 'vibealarm_audio'));
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }

      // Move file to persistent location
      final fileName = 'emotional_${emotion}_${DateTime.now().millisecondsSinceEpoch}.wav';
      final destPath = path.join(audioDir.path, fileName);
      final tempFile = File(tempFilePath);
      await tempFile.copy(destPath);
      // Optionally delete temp file
      try { await tempFile.delete(); } catch (_) {}

      // Gather metadata
      final fileStat = await File(destPath).stat();
      final fileSize = fileStat.size.toString();

      final audioFile = AudioFile(
        name: _buildNameFromText(text, emotion),
        text: text,
        mood: emotion,
        localPath: destPath,
        createdAt: DateTime.now(),
        voiceName: voice,
        pitch: null,
        speed: null,
        languageCode: null,
        duration: null, // Unknown without decoding; leave null
        fileSize: fileSize,
        isGenerated: true,
        isCustomUpload: false,
      );

      final id = await _dbHelper.insertAudio(audioFile.toJson());
      return audioFile.copyWith(id: id);
    } catch (e) {
      print('Failed to persist generated audio: $e');
      return null;
    }
  }

  String _buildNameFromText(String text, String emotion) {
    final clean = text.trim();
    final preview = clean.length > 24 ? '${clean.substring(0, 24)}…' : clean;
    return preview.isEmpty ? 'Emotional TTS ($emotion)' : '$preview ($emotion)';
  }

  Future<void> playAudioFile(String filePath) async {
    try {
      print('Playing audio file: $filePath');
      await _audioPlayer.play(DeviceFileSource(filePath));
      print('Audio playback started');
    } catch (e) {
      print('Error playing audio: $e');
    }
  }
  
  Future<AudioFile?> generateAndPlay({
    required String text,
    String emotion = 'neutral', 
    String voice = 'female_1',
  }) async {
    print('\n=== Generate and Play Request ===');
    final tempPath = await generateSpeech(
      text: text,
      emotion: emotion,
      voice: voice,
    );
    
    if (tempPath == null) {
      print('=== Generation Failed ===\n');
      return null;
    }

    // Persist to DB and app storage
    final saved = await _persistGeneratedAudio(
      tempFilePath: tempPath,
      text: text,
      emotion: emotion,
      voice: voice,
    );

    if (saved != null) {
      await playAudioFile(saved.localPath);
      print('=== Generation Complete (Saved to DB) ===\n');
    }
    return saved;
  }
  
  void dispose() {
    _audioPlayer.dispose();
  }
}