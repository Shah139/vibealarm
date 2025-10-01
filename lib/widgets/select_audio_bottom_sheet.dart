import 'package:flutter/material.dart';
import '../models/audio_file.dart';
import '../services/audio_library_service.dart';
import '../services/audio_player_service.dart';

class SelectAudioBottomSheet extends StatefulWidget {
  const SelectAudioBottomSheet({super.key});

  @override
  State<SelectAudioBottomSheet> createState() => _SelectAudioBottomSheetState();
}

class _SelectAudioBottomSheetState extends State<SelectAudioBottomSheet> {
  final AudioLibraryService _audioLibraryService = AudioLibraryService();
  final AudioPlayerService _audioPlayer = AudioPlayerService();
  bool _isLoading = true;
  List<AudioFile> _audioFiles = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final files = await _audioLibraryService.getAllAvailableAudio();
      if (mounted) {
        setState(() {
          _audioFiles = files;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _preview(AudioFile audio) async {
    try {
      await _audioPlayer.initialize();
      await _audioPlayer.previewAudio(audio);
    } catch (_) {}
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.library_music, color: Color(0xFF4A90E2)),
                  const SizedBox(width: 8),
                  const Text('Select Audio from Library', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF4A90E2)))
                  : ListView.builder(
                      itemCount: _audioFiles.length,
                      itemBuilder: (context, index) {
                        final audio = _audioFiles[index];
                        return ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: audio.isGenerated
                                  ? const Color(0xFF4A90E2)
                                  : audio.isCustomUpload
                                      ? const Color(0xFF9B59B6)
                                      : const Color(0xFF27AE60),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              audio.isGenerated
                                  ? Icons.music_note
                                  : audio.isCustomUpload
                                      ? Icons.upload_file
                                      : Icons.library_music,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          title: Text(audio.name ?? 'Unknown Audio', style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            audio.isGenerated
                                ? 'Generated • ${audio.mood}'
                                : audio.isCustomUpload
                                    ? 'Custom Upload'
                                    : 'Pre-installed',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.play_arrow),
                            onPressed: () => _preview(audio),
                          ),
                          onTap: () => Navigator.of(context).pop<AudioFile>(audio),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
} 