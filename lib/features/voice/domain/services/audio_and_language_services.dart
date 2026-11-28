import '../models/voice_language.dart';

class RecordedAudio {
  const RecordedAudio({
    required this.filePath,
    required this.duration,
    required this.mimeType,
  });

  final String filePath;
  final Duration duration;
  final String mimeType;
}

/// Provider abstraction for recording audio clips for Cloud STT V2 (Phase 8).
abstract class AudioRecordingService {
  bool get isSupported;

  Future<void> startRecording();

  Future<RecordedAudio?> stopRecording();

  Future<void> cancelRecording();
}

/// Manages active shopkeeper language preference and supported locales.
abstract class VoiceLanguageService {
  VoiceLanguage get activeLanguage;

  List<VoiceLanguage> get supportedLanguages;

  Future<void> setLanguage(VoiceLanguage language);
}

