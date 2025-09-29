import 'dart:io';
import '../models/audio_file.dart';
import '../services/tts_service.dart';
import '../services/database_helper.dart';

class AudioLibraryService {
  static final AudioLibraryService _instance = AudioLibraryService._internal();
  factory AudioLibraryService() => _instance;
  AudioLibraryService._internal();

  final TTSService _ttsService = TTSService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Get all available audio files (both generated and pre-installed)
  Future<List<AudioFile>> getAllAvailableAudio() async {
    try {
      final List<AudioFile> allAudio = [];
      
      // Get generated audio files
      final generatedAudio = await _ttsService.getAllAudioFiles();
      allAudio.addAll(generatedAudio);
      
      // Get pre-installed audio files
      final preInstalledAudio = await _getPreInstalledAudio();
      allAudio.addAll(preInstalledAudio);
      
      // Get custom uploaded audio files
      final customAudio = await _getCustomUploadedAudio();
      allAudio.addAll(customAudio);
      
      // Sort by creation date (newest first)
      allAudio.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return allAudio;
    } catch (e) {
      print('Error getting all available audio: $e');
      return [];
    }
  }

  /// Get pre-installed audio files from the audio_library table
  Future<List<AudioFile>> getPreInstalledAudio() async {
    return await _getPreInstalledAudio();
  }

  /// Get generated audio files only
  Future<List<AudioFile>> getGeneratedAudio() async {
    try {
      return await _ttsService.getAllAudioFiles();
    } catch (e) {
      print('Error getting generated audio: $e');
      return [];
    }
  }

  /// Get audio files by category
  Future<List<AudioFile>> getAudioByCategory(String category) async {
    try {
      final allAudio = await getAllAvailableAudio();
      return allAudio.where((audio) => audio.mood.toLowerCase() == category.toLowerCase()).toList();
    } catch (e) {
      print('Error getting audio by category: $e');
      return [];
    }
  }

  /// Get audio files by mood
  Future<List<AudioFile>> getAudioByMood(String mood) async {
    try {
      final allAudio = await getAllAvailableAudio();
      return allAudio.where((audio) => audio.mood.toLowerCase() == mood.toLowerCase()).toList();
    } catch (e) {
      print('Error getting audio by mood: $e');
      return [];
    }
  }

  /// Search audio files by name or text
  Future<List<AudioFile>> searchAudio(String query) async {
    try {
      final allAudio = await getAllAvailableAudio();
      final lowercaseQuery = query.toLowerCase();
      
      return allAudio.where((audio) {
        final name = audio.name?.toLowerCase() ?? '';
        final text = audio.text?.toLowerCase() ?? '';
        final mood = audio.mood.toLowerCase();
        
        return name.contains(lowercaseQuery) || 
               text.contains(lowercaseQuery) || 
               mood.contains(lowercaseQuery);
      }).toList();
    } catch (e) {
      print('Error searching audio: $e');
      return [];
    }
  }

  /// Get audio file by ID
  Future<AudioFile?> getAudioById(String id) async {
    try {
      final allAudio = await getAllAvailableAudio();
      return allAudio.where((audio) => audio.id.toString() == id).firstOrNull;
    } catch (e) {
      print('Error getting audio by ID: $e');
      return null;
    }
  }

  /// Check if audio file exists and is valid
  Future<bool> isAudioFileValid(AudioFile audio) async {
    try {
      if (audio.localPath.isEmpty) return false;
      
      final file = File(audio.localPath);
      if (!await file.exists()) return false;
      
      final fileSize = await file.length();
      return fileSize > 0;
    } catch (e) {
      return false;
    }
  }

  /// Get audio file statistics
  Future<Map<String, dynamic>> getAudioStats() async {
    try {
      final allAudio = await getAllAvailableAudio();
      final generatedAudio = await getGeneratedAudio();
      final preInstalledAudio = await getPreInstalledAudio();
      
      // Count by mood
      final moodCounts = <String, int>{};
      for (final audio in allAudio) {
        moodCounts[audio.mood] = (moodCounts[audio.mood] ?? 0) + 1;
      }
      
      // Count by language
      final languageCounts = <String, int>{};
      for (final audio in allAudio) {
        if (audio.languageCode != null) {
          languageCounts[audio.languageCode!] = (languageCounts[audio.languageCode!] ?? 0) + 1;
        }
      }
      
      return {
        'totalAudio': allAudio.length,
        'generatedAudio': generatedAudio.length,
        'preInstalledAudio': preInstalledAudio.length,
        'moodCounts': moodCounts,
        'languageCounts': languageCounts,
        'totalDuration': allAudio.fold<int>(0, (sum, audio) => sum + (audio.duration ?? 0)),
      };
    } catch (e) {
      print('Error getting audio stats: $e');
      return {};
    }
  }

  /// Initialize the audio library with default files
  Future<void> initializeLibrary() async {
    try {
      await _dbHelper.initializeAudioLibrary();
      print('Audio library service initialized successfully');
    } catch (e) {
      print('Error initializing audio library service: $e');
    }
  }

  /// Private method to get pre-installed audio files
  Future<List<AudioFile>> _getPreInstalledAudio() async {
    try {
      final db = await _dbHelper.database;
      final preInstalledData = await db.query('audio_library', orderBy: 'name ASC');
      
      return preInstalledData.map((data) {
        return AudioFile(
          id: int.tryParse(data['id']?.toString() ?? '0') ?? 0,
          name: data['name']?.toString() ?? 'Unknown Audio',
          text: 'Pre-installed audio file',
          mood: data['category']?.toString() ?? 'Default',
          localPath: data['filePath']?.toString() ?? '', // Use filePath from audio_library table
          createdAt: DateTime.tryParse(data['createdAt']?.toString() ?? '') ?? DateTime.now(),
          voiceName: 'System',
          pitch: 1.0,
          speed: 1.0,
          languageCode: 'en-US',
          duration: data['duration'] != null ? int.tryParse(data['duration'].toString()) ?? 30 : 30,
          fileSize: '0',
          isGenerated: false,
          isCustomUpload: false,
        );
      }).toList();
    } catch (e) {
      print('Error getting pre-installed audio: $e');
      return [];
    }
  }

  /// Private method to get custom uploaded audio files
  Future<List<AudioFile>> _getCustomUploadedAudio() async {
    try {
      final db = await _dbHelper.database;
      final customAudioData = await db.query(
        'audio',
        where: 'isCustomUpload = ?',
        whereArgs: [1],
        orderBy: 'name ASC',
      );

      return customAudioData.map((data) {
        return AudioFile(
          id: int.tryParse(data['id']?.toString() ?? '0') ?? 0,
          name: data['name']?.toString() ?? 'Unknown Audio',
          text: data['text']?.toString() ?? '',
          mood: data['mood']?.toString() ?? 'Default',
          localPath: data['localPath']?.toString() ?? '',
          createdAt: DateTime.tryParse(data['createdAt']?.toString() ?? '') ?? DateTime.now(),
          voiceName: data['voiceName']?.toString() ?? 'System',
          pitch: double.tryParse(data['pitch']?.toString() ?? '1.0') ?? 1.0,
          speed: double.tryParse(data['speed']?.toString() ?? '1.0') ?? 1.0,
          languageCode: data['languageCode']?.toString() ?? 'en-US',
          duration: data['duration'] != null ? int.tryParse(data['duration'].toString()) ?? 30 : 30,
          fileSize: data['fileSize']?.toString() ?? '0',
          isGenerated: false,
          isCustomUpload: true,
        );
      }).toList();
    } catch (e) {
      print('Error getting custom uploaded audio: $e');
      return [];
    }
  }

  /// Delete an audio file (only for generated ones)
  Future<bool> deleteAudio(int audioId) async {
    try {
      final audio = await getAudioById(audioId.toString());
      if (audio == null) return false;
      
      // Only allow deletion of generated audio files
      if (!audio.isGenerated) {
        print('Cannot delete pre-installed audio files');
        return false;
      }
      
      return await _ttsService.deleteAudioFile(audioId);
    } catch (e) {
      print('Error deleting audio: $e');
      return false;
    }
  }

  /// Export audio library information
  Future<Map<String, dynamic>> exportLibraryInfo() async {
    try {
      final allAudio = await getAllAvailableAudio();
      final stats = await getAudioStats();
      
      return {
        'exportDate': DateTime.now().toIso8601String(),
        'totalAudio': allAudio.length,
        'stats': stats,
        'audioFiles': allAudio.map((audio) => {
          'id': audio.id,
          'name': audio.name,
          'mood': audio.mood,
          'category': audio.isGenerated ? 'Generated' : 'Pre-installed',
          'language': audio.languageCode,
          'duration': audio.duration,
          'createdAt': audio.createdAt.toIso8601String(),
        }).toList(),
      };
    } catch (e) {
      print('Error exporting library info: $e');
      return {};
    }
  }
} 