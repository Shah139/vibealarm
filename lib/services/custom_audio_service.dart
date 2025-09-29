import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../models/audio_file.dart';
import 'database_helper.dart';

class CustomAudioService {
  static final CustomAudioService _instance = CustomAudioService._internal();
  factory CustomAudioService() => _instance;
  CustomAudioService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Supported audio file extensions
  static const List<String> supportedExtensions = [
    'mp3', 'wav', 'aac', 'ogg', 'm4a', 'flac'
  ];

  /// Maximum file size in bytes (50MB)
  static const int maxFileSize = 50 * 1024 * 1024;

  /// Pick and upload a custom audio file
  Future<AudioFile?> uploadCustomAudio() async {
    try {
      // Pick audio file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: supportedExtensions,
        allowMultiple: false,
        withData: false,
      );

      if (result == null || result.files.isEmpty) {
        return null;
      }

      final file = result.files.first;
      final filePath = file.path;
      
      if (filePath == null) {
        throw Exception('File path is null');
      }

      // Validate file
      await _validateAudioFile(filePath, file.size);

      // Copy file to app directory
      final localPath = await _copyFileToAppDirectory(filePath, file.name);

      // Create audio file object
      final audioFile = AudioFile(
        id: 0, // Will be set by database
        name: _generateCustomAudioName(file.name),
        text: 'Custom uploaded audio file',
        mood: 'Custom',
        localPath: localPath,
        createdAt: DateTime.now(),
        voiceName: 'User Upload',
        pitch: 1.0,
        speed: 1.0,
        languageCode: 'en-US',
        duration: await _getAudioDuration(localPath),
        fileSize: file.size.toString(),
        isGenerated: false,
        isCustomUpload: true, // New field to distinguish custom uploads
      );

      // Save to database
      final audioId = await _dbHelper.insertAudio(audioFile.toJson());
      final savedAudioFile = audioFile.copyWith(id: audioId);

      return savedAudioFile;
    } catch (e) {
      print('Error uploading custom audio: $e');
      rethrow;
    }
  }

  /// Pick multiple audio files
  Future<List<AudioFile>> uploadMultipleCustomAudio() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: supportedExtensions,
        allowMultiple: true,
        withData: false,
      );

      if (result == null || result.files.isEmpty) {
        return [];
      }

      final List<AudioFile> uploadedFiles = [];
      
      for (final file in result.files) {
        try {
          final filePath = file.path;
          if (filePath == null) continue;

          // Validate file
          await _validateAudioFile(filePath, file.size);

          // Copy file to app directory
          final localPath = await _copyFileToAppDirectory(filePath, file.name);

          // Create audio file object
          final audioFile = AudioFile(
            id: 0,
            name: _generateCustomAudioName(file.name),
            text: 'Custom uploaded audio file',
            mood: 'Custom',
            localPath: localPath,
            createdAt: DateTime.now(),
            voiceName: 'User Upload',
            pitch: 1.0,
            speed: 1.0,
            languageCode: 'en-US',
            duration: await _getAudioDuration(localPath),
            fileSize: file.size.toString(),
            isGenerated: false,
            isCustomUpload: true,
          );

          // Save to database
          final audioId = await _dbHelper.insertAudio(audioFile.toJson());
          final savedAudioFile = audioFile.copyWith(id: audioId);
          uploadedFiles.add(savedAudioFile);
        } catch (e) {
          print('Error uploading file ${file.name}: $e');
          // Continue with other files
        }
      }

      return uploadedFiles;
    } catch (e) {
      print('Error uploading multiple custom audio files: $e');
      rethrow;
    }
  }

  /// Validate audio file before upload
  Future<void> _validateAudioFile(String filePath, int fileSize) async {
    // Check file size
    if (fileSize > maxFileSize) {
      throw Exception('File size exceeds maximum limit of ${(maxFileSize / (1024 * 1024)).toStringAsFixed(1)}MB');
    }

    // Check file extension
    final extension = path.extension(filePath).toLowerCase().replaceAll('.', '');
    if (!supportedExtensions.contains(extension)) {
      throw Exception('Unsupported file format. Supported formats: ${supportedExtensions.join(', ')}');
    }

    // Check if file exists and is readable
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('File does not exist');
    }

    // Check if file is not empty
    if (fileSize == 0) {
      throw Exception('File is empty');
    }

    // Try to read file to ensure it's accessible
    try {
      await file.openRead(0, 1024).first;
    } catch (e) {
      throw Exception('File is not accessible or corrupted');
    }
  }

  /// Copy file to app's audio directory
  Future<String> _copyFileToAppDirectory(String sourcePath, String fileName) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final audioDir = Directory('${appDir.path}/vibealarm_audio');
      
      // Create audio directory if it doesn't exist
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }

      // Generate unique filename to avoid conflicts
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = path.extension(fileName);
      final baseName = path.basenameWithoutExtension(fileName);
      final uniqueFileName = '${baseName}_$timestamp$extension';
      
      final destinationPath = path.join(audioDir.path, uniqueFileName);
      
      // Copy file
      final sourceFile = File(sourcePath);
      final destinationFile = await sourceFile.copy(destinationPath);
      
      return destinationFile.path;
    } catch (e) {
      throw Exception('Failed to copy file to app directory: $e');
    }
  }

  /// Generate a name for custom audio file
  String _generateCustomAudioName(String originalFileName) {
    final baseName = path.basenameWithoutExtension(originalFileName);
    // Clean the name and limit length
    final cleanName = baseName
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    
    return cleanName.length > 30 ? '${cleanName.substring(0, 30)}...' : cleanName;
  }

  /// Get audio duration (placeholder - in real implementation, you'd use audio metadata)
  Future<int> _getAudioDuration(String filePath) async {
    try {
      // This is a placeholder. In a real implementation, you'd use:
      // - just_audio package to get duration
      // - audio metadata libraries
      // - FFmpeg for more accurate duration
      
      // For now, return a default duration
      return 30; // 30 seconds default
    } catch (e) {
      return 30; // Fallback duration
    }
  }

  /// Get custom uploaded audio files
  Future<List<AudioFile>> getCustomUploadedAudio() async {
    try {
      final allAudio = await _dbHelper.getAllAudio();
      return allAudio
          .where((audio) => audio['isCustomUpload'] == 1)
          .map((audio) => AudioFile.fromJson(audio))
          .toList();
    } catch (e) {
      print('Error getting custom uploaded audio: $e');
      return [];
    }
  }

  /// Delete custom uploaded audio file
  Future<bool> deleteCustomAudio(int audioId) async {
    try {
      // Get audio file from database
      final audio = await _dbHelper.getAudioById(audioId);
      if (audio == null) return false;

      // Only allow deletion of custom uploaded files
      if (audio['isCustomUpload'] != 1) {
        throw Exception('Only custom uploaded audio files can be deleted');
      }

      final localPath = audio['localPath'] as String;
      
      // Delete from local storage
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }

      // Delete from database
      await _dbHelper.deleteAudio(audioId);

      return true;
    } catch (e) {
      print('Error deleting custom audio: $e');
      return false;
    }
  }

  /// Get upload statistics
  Future<Map<String, dynamic>> getUploadStats() async {
    try {
      final customAudio = await getCustomUploadedAudio();
      final totalSize = customAudio.fold<int>(0, (sum, audio) {
        return sum + (int.tryParse(audio.fileSize ?? '0') ?? 0);
      });

      return {
        'totalFiles': customAudio.length,
        'totalSize': totalSize,
        'formattedSize': _formatFileSize(totalSize),
        'supportedFormats': supportedExtensions,
        'maxFileSize': maxFileSize,
        'formattedMaxSize': _formatFileSize(maxFileSize),
      };
    } catch (e) {
      print('Error getting upload stats: $e');
      return {};
    }
  }

  /// Format file size in human-readable format
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Check if file format is supported
  bool isFileFormatSupported(String fileName) {
    final extension = path.extension(fileName).toLowerCase().replaceAll('.', '');
    return supportedExtensions.contains(extension);
  }

  /// Check if file size is within limits
  bool isFileSizeValid(int fileSize) {
    return fileSize <= maxFileSize && fileSize > 0;
  }

  /// Get supported file formats as a formatted string
  String getSupportedFormatsString() {
    return supportedExtensions.map((ext) => '.$ext').join(', ');
  }
} 