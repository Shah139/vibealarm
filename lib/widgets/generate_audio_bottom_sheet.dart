import 'package:flutter/material.dart';
import '../models/audio_file.dart';
import '../services/tts_service.dart';
import '../models/voice_config.dart';

class GenerateAudioBottomSheet extends StatefulWidget {
  final String initialMood;
  final String initialLanguage;

  const GenerateAudioBottomSheet({
    super.key,
    this.initialMood = 'Energetic',
    this.initialLanguage = 'en-US',
  });

  @override
  State<GenerateAudioBottomSheet> createState() => _GenerateAudioBottomSheetState();
}

class _GenerateAudioBottomSheetState extends State<GenerateAudioBottomSheet> {
  final TTSService _ttsService = TTSService();
  final TextEditingController _messageController = TextEditingController();

  late String _selectedMood;
  late String _selectedLanguage;
  bool _isGenerating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedMood = widget.initialMood;
    _selectedLanguage = widget.initialLanguage;
  }

  bool _canGenerate() {
    final text = _messageController.text.trim();
    return !_isGenerating && text.isNotEmpty && text.length >= 3;
  }

  Future<void> _onGenerate() async {
    final text = _messageController.text.trim();
    if (text.length < 3) return;

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      final audio = await _ttsService.generateAudio(
        text: text,
        mood: _selectedMood,
        languageCode: _selectedLanguage,
      );
      if (mounted) {
        Navigator.of(context).pop<AudioFile>(audio);
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isGenerating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final moodOptions = VoiceConfig.getAvailableMoods();
    final languageOptions = VoiceConfig.getAvailableLanguages();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.music_note, color: Color(0xFF4A90E2)),
                const SizedBox(width: 8),
                const Text('Generate New Audio', style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedMood,
              decoration: InputDecoration(
                labelText: 'Mood',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: moodOptions.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) => setState(() => _selectedMood = v ?? _selectedMood),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedLanguage,
              decoration: InputDecoration(
                labelText: 'Language',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: languageOptions.map((l) => DropdownMenuItem(value: l, child: Text(l == 'en-US' ? 'English' : 'বাংলা (Bangla)'))).toList(),
              onChanged: (v) => setState(() => _selectedLanguage = v ?? _selectedLanguage),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _messageController,
              maxLines: 3,
              maxLength: 100,
              decoration: InputDecoration(
                hintText: 'Enter your custom alarm message... (minimum 3 characters)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                counterText: '${_messageController.text.length}/100 characters',
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 6),
              Text(_errorMessage!, style: TextStyle(color: Colors.red[700], fontSize: 12)),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _canGenerate() ? _onGenerate : null,
                icon: _isGenerating
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                    : const Icon(Icons.music_note),
                label: Text(_isGenerating ? 'Generating...' : 'Generate Audio'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A90E2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 