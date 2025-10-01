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

      return savedAudioFile;
    } catch (e) {
      print('Error uploading custom audio: $e');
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
      await file.openRead().first;
    } catch (e) {
      throw Exception('Failed to read file: $e');
    }
  }

  /// Copy selected file to app directory
  Future<String> _copyFileToAppDirectory(String sourcePath, String originalName) async {
    final appDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(path.join(appDir.path, 'vibealarm_audio'));

    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }

    // Ensure a unique, safe filename
    final sanitizedName = originalName.replaceAll(RegExp(r'[^A-Za-z0-9_\.-]'), '_');
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final destFileName = 'custom_${timestamp}_$sanitizedName';
    final destPath = path.join(audioDir.path, destFileName);

    // Copy the file
    final sourceFile = File(sourcePath);
    final destFile = await sourceFile.copy(destPath);
    return destFile.path;
  }

  /// Get audio duration (placeholder - in real implementation, you'd use audio metadata)
  Future<int> _getAudioDuration(String filePath) async {
    try {
      return 30; // Placeholder
    } catch (e) {
      return 30; // Fallback duration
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