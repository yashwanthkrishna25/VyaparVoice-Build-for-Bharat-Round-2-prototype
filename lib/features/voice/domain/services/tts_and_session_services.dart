import '../models/conversation_session.dart';
import '../models/voice_language.dart';

class TtsAvailability {
  const TtsAvailability({
    required this.isReady,
    required this.providerName,
    this.message,
  });

  final bool isReady;
  final String providerName;
  final String? message;
}

/// Provider abstraction for Google Cloud TTS, Gemini TTS, or flutter_tts fallback.
abstract class TextToSpeechService {
  Future<TtsAvailability> checkAvailability(VoiceLanguage language);

  Future<void> speak({
    required String text,
    required VoiceLanguage language,
  });

  Future<void> stop();
}

/// Repository for bounded voice conversation session persistence.
abstract class VoiceSessionRepository {
  Future<void> saveSessionSnapshot(ConversationSession session);

  Future<ConversationSession?> loadLatestSession();
}

