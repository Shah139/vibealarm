# Audio Library Feature

## Overview
The VibeAlarm app now includes an enhanced audio library feature that allows users to choose between generating new audio files or selecting from existing ones when creating alarms.

## Features

### 1. Dual Audio Mode
- **Generate New Audio**: Create custom audio using Google Cloud TTS with selected mood and language
- **Use Existing Audio**: Select from previously generated audio files or pre-installed sounds

### 2. Audio Library Management
- **Generated Audio**: User-created audio files stored locally
- **Pre-installed Audio**: System-provided audio files (like fire_alarm.mp3)
- **Audio Validation**: Automatic validation of audio file integrity
- **Search & Filter**: Find audio files by mood, language, or name

### 3. Smart Audio Selection
- Visual indicators for audio type (Generated vs Pre-installed)
- Preview functionality for all audio files
- Audio metadata display (duration, language, mood)
- Delete option only for user-generated audio files

## How It Works

### Creating Alarms with Existing Audio
1. Navigate to "Create Alarm" screen
2. Toggle to "Use Existing" audio mode
3. Browse available audio files from the library
4. Preview and select desired audio
5. Set alarm time and frequency
6. Save alarm with selected audio

### Audio Library Structure
```
assets/tunes/
├── fire_alarm.mp3 (pre-installed)
├── gentle_wake.mp3 (placeholder)
├── energetic_morning.mp3 (placeholder)
└── nature_sounds.mp3 (placeholder)
```

### Database Tables
- **audio**: Stores generated TTS audio files
- **audio_library**: Stores pre-installed audio file references
- **alarms**: Links alarms to selected audio files

## Benefits

1. **Faster Alarm Creation**: No need to generate new audio every time
2. **Consistent Audio Experience**: Reuse favorite audio files
3. **Reduced API Usage**: Lower Google Cloud TTS costs
4. **Better User Experience**: Quick access to proven audio files
5. **Storage Efficiency**: Avoid duplicate audio generation

## Technical Implementation

### Services
- **AudioLibraryService**: Manages audio library operations
- **TTSService**: Handles audio generation (existing)
- **DatabaseHelper**: Manages audio storage and retrieval

### Key Methods
- `getAllAvailableAudio()`: Combines generated and pre-installed audio
- `initializeLibrary()`: Sets up default audio library
- `isAudioFileValid()`: Validates audio file integrity
- `searchAudio()`: Finds audio files by query

### Audio File Model
```dart
class AudioFile {
  final int id;
  final String? name;
  final String? text;
  final String mood;
  final String localPath;
  final DateTime createdAt;
  final String? voiceName;
  final double? pitch;
  final double? speed;
  final String? languageCode;
  final int? duration;
  final String? fileSize;
  final bool isGenerated; // Key field for distinguishing audio types
}
```

## Usage Examples

### Select Existing Audio
```dart
// User chooses "Use Existing" mode
final audioLibraryService = AudioLibraryService();
final availableAudio = await audioLibraryService.getAllAvailableAudio();

// Show selection dialog
final selectedAudio = await showAudioSelectionDialog(availableAudio);

// Create alarm with selected audio
final alarm = Alarm(
  audio: selectedAudio.localPath,
  audioName: selectedAudio.name ?? 'Selected Audio',
  // ... other alarm properties
);
```

### Generate New Audio
```dart
// User chooses "Generate New" mode
final ttsService = TTSService();
final newAudio = await ttsService.generateAudio(
  text: "Wake up, it's time to start your day!",
  mood: "Energetic",
  languageCode: "en-US",
);

// Create alarm with generated audio
final alarm = Alarm(
  audio: newAudio.localPath,
  audioName: newAudio.name ?? 'Generated Audio',
  // ... other alarm properties
);
```

## Future Enhancements

1. **Audio Categories**: Group audio files by theme or purpose
2. **Custom Audio Upload**: Allow users to upload their own audio files
3. **Audio Sharing**: Share favorite audio files between users
4. **Audio Analytics**: Track which audio files are most popular
5. **Batch Operations**: Manage multiple audio files at once

## Configuration

### Environment Variables
- `GOOGLE_TTS_API_KEY`: Required for audio generation
- `GOOGLE_TTS_BASE_URL`: TTS service endpoint

### Audio Library Initialization
The audio library is automatically initialized when the app starts, populating the database with default pre-installed audio file references.

## Troubleshooting

### Common Issues
1. **No Audio Files Available**: Check if audio library has been initialized
2. **Audio Playback Issues**: Verify audio file paths and permissions
3. **TTS Generation Fails**: Check API key and internet connection

### Debug Information
- Audio library initialization logs
- File validation results
- Database operation status
- Audio playback state

## Conclusion

The audio library feature significantly improves the user experience by providing quick access to existing audio files while maintaining the flexibility to generate new ones. This reduces the time needed to create alarms and provides a more consistent audio experience across multiple alarms. 