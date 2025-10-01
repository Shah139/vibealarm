import 'package:flutter/material.dart';
import '../models/alarm.dart';
import '../models/audio_file.dart';
import '../models/voice_config.dart';
import '../services/alarm_service.dart';
import '../services/tts_service.dart';
import '../services/audio_player_service.dart';
import '../services/database_helper.dart';
import '../services/audio_library_service.dart';
import 'dart:math';
import '../widgets/generate_audio_bottom_sheet.dart';
import '../widgets/select_audio_bottom_sheet.dart';

class CreateAlarmScreen extends StatefulWidget {
  const CreateAlarmScreen({super.key});

  @override
  State<CreateAlarmScreen> createState() => _CreateAlarmScreenState();
}

class _CreateAlarmScreenState extends State<CreateAlarmScreen> {
  TimeOfDay _selectedTime = TimeOfDay.now();
  String _selectedMood = 'Energetic';
  String _selectedFrequency = 'Once';
  String _selectedLanguage = 'en-US';
  
  bool? _useExistingAudio;
  
  final List<String> _moodOptions = VoiceConfig.getAvailableMoods();
  final List<String> _languageOptions = ['en-US', 'bn-IN'];
  final TextEditingController _messageController = TextEditingController();
  bool _isGeneratingAudio = false;
  bool _audioGenerated = false;
  AudioFile? _generatedAudio;
  AudioFile? _selectedExistingAudio;
  String? _errorMessage;

  final TTSService _ttsService = TTSService();
  final AudioPlayerService _audioPlayer = AudioPlayerService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final AudioLibraryService _audioLibraryService = AudioLibraryService();

  final List<String> _randomAlarmNames = [
    'Morning Wake Up',
    'Daily Alarm',
    'Work Alarm',
    'Study Time',
    'Exercise Reminder',
    'Meeting Alert',
    'Break Time',
    'Lunch Break',
    'Evening Alarm',
    'Bedtime Reminder',
    'Weekend Alarm',
    'Holiday Wake Up',
    'Travel Alarm',
    'Special Day',
    'Important Meeting',
    'Daily Routine',
    'Health Check',
    'Meditation Time',
    'Reading Hour',
    'Creative Time',
  ];

  String _getRandomAlarmName() {
    final random = Random();
    return _randomAlarmNames[random.nextInt(_randomAlarmNames.length)];
  }

  @override
  void dispose() {
    _messageController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Create Alarm',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Set Time', Icons.access_time),
            const SizedBox(height: 8),
            _buildTimePicker(),
            const SizedBox(height: 20),

            _buildSectionHeader('Audio Selection', Icons.music_note),
            const SizedBox(height: 8),
            
            _buildAudioModeToggle(),
            const SizedBox(height: 8),
            
            if (_useExistingAudio == true) ...[
              if (_selectedExistingAudio != null) _buildSelectedAudioSummary(),
            ] else if (_useExistingAudio == false) ...[
              if (_audioGenerated && _generatedAudio != null) _buildAudioGeneration(),
            ],
            
            const SizedBox(height: 20),

            _buildSectionHeader('Frequency', Icons.repeat),
            const SizedBox(height: 8),
            _buildFrequencySelector(),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: _canSave() ? _saveAlarm : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A90E2),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save Alarm',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF4A90E2),
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2C3E50),
          ),
        ),
      ],
    );
  }

  Widget _buildTimePicker() {
    return Card(
      child: InkWell(
        onTap: _selectTime,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F4FD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.access_time,
                  color: Color(0xFF4A90E2),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Alarm Time',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selectedTime.format(context),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Color(0xFF4A90E2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFrequencySelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: DropdownButtonFormField<String>(
          value: _selectedFrequency,
          decoration: InputDecoration(
            labelText: 'Repeat',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF4A90E2),
                width: 1.5,
              ),
            ),
          ),
          items: AlarmService.getFrequencyOptions().map((frequency) {
            return DropdownMenuItem(
              value: frequency,
              child: Text(frequency, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedFrequency = value;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildAudioGeneration() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.music_note,
                  color: Color(0xFF4A90E2),
                  size: 18,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Generated Audio',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.check_circle,
                  color: Colors.green[600],
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_generatedAudio != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4A90E2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.music_note,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _generatedAudio!.name ?? 'Generated Audio',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Mood: ${_generatedAudio!.mood}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _previewAudio,
                      icon: const Icon(Icons.play_arrow),
                      tooltip: 'Preview',
                    ),
                    IconButton(
                      onPressed: _regenerateAudio,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Regenerate',
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAudioModeToggle() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Audio Source',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2C3E50),
              ),
            ),
            const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        setState(() {
                          _useExistingAudio = false;
                          _selectedExistingAudio = null;
                          _audioGenerated = false;
                          _generatedAudio = null;
                        });
                        final generated = await showModalBottomSheet<AudioFile>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          builder: (context) => Padding(
                            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                            child: GenerateAudioBottomSheet(
                              initialMood: _selectedMood,
                              initialLanguage: _selectedLanguage,
                            ),
                          ),
                        );
                        if (generated != null) {
                          setState(() {
                            _generatedAudio = generated;
                            _audioGenerated = true;
                            _useExistingAudio = false;
                          });
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Generated: ${generated.name ?? 'Audio'}')),
                            );
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (_useExistingAudio == false)
                              ? const Color(0xFF4A90E2).withOpacity(0.1)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (_useExistingAudio == false)
                                ? const Color(0xFF4A90E2)
                                : Colors.grey[300]!,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.music_note,
                              color: (_useExistingAudio == false)
                                  ? const Color(0xFF4A90E2)
                                  : Colors.grey[600],
                              size: 20,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Generate New',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: (_useExistingAudio == false)
                                    ? const Color(0xFF4A90E2)
                                    : Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Create custom audio',
                              style: TextStyle(
                                fontSize: 11,
                                color: (_useExistingAudio == false)
                                    ? const Color(0xFF4A90E2)
                                    : Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        setState(() {
                          _useExistingAudio = true;
                          _audioGenerated = false;
                          _generatedAudio = null;
                        });
                        final selected = await showModalBottomSheet<AudioFile>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          builder: (context) => const SelectAudioBottomSheet(),
                        );
                        if (selected != null) {
                          setState(() {
                            _selectedExistingAudio = selected;
                          });
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Selected: ${selected.name ?? 'Audio'}')),
                            );
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (_useExistingAudio == true)
                              ? const Color(0xFF4A90E2).withOpacity(0.1)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (_useExistingAudio == true)
                                ? const Color(0xFF4A90E2)
                                : Colors.grey[300]!,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.library_music,
                              color: (_useExistingAudio == true)
                                  ? const Color(0xFF4A90E2)
                                  : Colors.grey[600],
                              size: 20,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Use Existing',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: (_useExistingAudio == true)
                                    ? const Color(0xFF4A90E2)
                                    : Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Select from library',
                              style: TextStyle(
                                fontSize: 11,
                                color: (_useExistingAudio == true)
                                    ? const Color(0xFF4A90E2)
                                    : Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedAudioSummary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.music_note,
                  color: Color(0xFF4A90E2),
                  size: 18,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Selected Audio',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const Spacer(),
                if (_selectedExistingAudio != null)
                  Icon(
                    Icons.check_circle,
                    color: Colors.green[600],
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            
            if (_selectedExistingAudio != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F4FD),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF4A90E2).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4A90E2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.music_note,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedExistingAudio!.name ?? 'Unknown Audio',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Mood: ${_selectedExistingAudio!.mood}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _previewAudioInDialog(_selectedExistingAudio!),
                      icon: const Icon(Icons.play_arrow),
                      tooltip: 'Preview',
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _selectedExistingAudio = null;
                        });
                      },
                      icon: const Icon(Icons.close),
                      tooltip: 'Remove',
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF4A90E2),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _previewAudio() async {
    if (_generatedAudio == null) return;

    try {
      await _audioPlayer.initialize();
      await _audioPlayer.previewAudio(_generatedAudio!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Playing: ${_generatedAudio!.name ?? 'Generated Audio'}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to preview audio: $e')),
        );
      }
    }
  }

  void _regenerateAudio() {
    setState(() {
      _audioGenerated = false;
      _generatedAudio = null;
      _errorMessage = null;
    });
  }

  bool _canSave() {
    if (_useExistingAudio == true) {
      return _selectedExistingAudio != null;
    } else if (_useExistingAudio == false) {
      final messageText = _messageController.text.trim();
      return messageText.isNotEmpty && 
             messageText.length >= 3 && 
             _audioGenerated;
    }
    return false;
  }

  bool _canGenerateAudio() {
    if (_useExistingAudio == true) return false;
    
    final messageText = _messageController.text.trim();
    return messageText.isNotEmpty && 
           messageText.length >= 3 && 
           !_isGeneratingAudio;
  }

  void _saveAlarm() async {
    AudioFile? audioToUse;
    String audioName = '';
    
    if (_useExistingAudio == true && _selectedExistingAudio != null) {
      audioToUse = _selectedExistingAudio;
      audioName = _selectedExistingAudio!.name ?? 'Selected Audio';
    } else if (_useExistingAudio == false && _generatedAudio != null) {
      audioToUse = _generatedAudio;
      audioName = _generatedAudio!.name ?? 'Generated Audio';
    } else {
      setState(() {
        _errorMessage = 'Please generate or select an audio before saving the alarm';
      });
      return;
    }

    try {
      final alarm = Alarm(
        id: AlarmService.generateId(),
        time: '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
        period: _selectedTime.hour < 12 ? 'AM' : 'PM',
        frequency: _selectedFrequency,
        audio: audioToUse!.localPath,
        audioName: audioName,
        isActive: true,
        message: (_useExistingAudio == true) ? _getRandomAlarmName() : _messageController.text.trim(),
        mood: (_useExistingAudio == true) ? _selectedExistingAudio!.mood : _selectedMood,
        createdAt: DateTime.now(),
      );

      await AlarmService.addAlarm(alarm);

      if (mounted) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Alarm Created!'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (_useExistingAudio == true)
                        ? 'Your alarm has been set for ${_selectedTime.format(context)} using existing audio.'
                        : 'Your alarm has been set for ${_selectedTime.format(context)} with the mood "$_selectedMood".',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Audio: $audioName',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A90E2),
                    ),
                  ),
                  if (_useExistingAudio == true) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Using existing audio from library',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Great!'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to save alarm: $e';
      });
    }
  }

  Future<void> _previewAudioInDialog(AudioFile audio) async {
    try {
      await _audioPlayer.initialize();
      await _audioPlayer.previewAudio(audio);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Playing: ${audio.name ?? 'Audio'}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to preview audio: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}