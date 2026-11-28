import '../models/voice_language.dart';

class SpeechAvailability {
  const SpeechAvailability({
    required this.isAvailable,
    required this.supportedLocales,
    this.statusMessage,
  });

  final bool isAvailable;
  final List<String> supportedLocales;
  final String? statusMessage;
}

class SpeechRecognitionEvent {
  const SpeechRecognitionEvent({
    required this.transcript,
    required this.isFinal,
    this.confidence,
  });

  final String transcript;
  final bool isFinal;
  final double? confidence;
}

/// Provider abstraction for device STT (`speech_to_text`) or cloud STT.
abstract class SpeechRecognitionService {
  Future<SpeechAvailability> checkAvailability(VoiceLanguage language);

  Stream<SpeechRecognitionEvent> startListening({
    required VoiceLanguage language,
  });

  Future<void> stopListening();

  Future<void> cancelListening();
}

