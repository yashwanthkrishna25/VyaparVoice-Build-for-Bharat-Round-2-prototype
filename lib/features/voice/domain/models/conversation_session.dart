import 'voice_intent.dart';
import 'voice_language.dart';
import 'voice_status.dart';

enum TurnSpeaker { user, assistant, system }

/// Single turn in the bounded conversation history.
class VoiceTurn {
  const VoiceTurn({
    required this.id,
    required this.speaker,
    required this.text,
    required this.timestamp,
    required this.language,
    this.isEdited = false,
    this.badgeText,
  });

  final String id;
  final TurnSpeaker speaker;
  final String text;
  final DateTime timestamp;
  final VoiceLanguage language;
  final bool isEdited;
  final String? badgeText;
}

/// Immutable state snapshot for the VyaparVoice conversation state machine.
class ConversationSession {
  const ConversationSession({
    required this.sessionId,
    required this.status,
    required this.language,
    this.liveTranscript = '',
    this.editableTranscript = '',
    this.isEditingTranscript = false,
    this.pendingTransaction,
    this.clarificationQuestion,
    this.lastAssistantMessage,
    this.errorMessage,
    this.turns = const [],
    this.isOnline = true,
    this.isPlayingAudio = false,
    this.confirmationExpiresAt,
  });

  factory ConversationSession.initial({
    required String sessionId,
    VoiceLanguage language = VoiceLanguage.hindi,
    bool isOnline = true,
  }) {
    return ConversationSession(
      sessionId: sessionId,
      status: isOnline ? VoiceStatus.idle : VoiceStatus.offline,
      language: language,
      isOnline: isOnline,
    );
  }

  final String sessionId;
  final VoiceStatus status;
  final VoiceLanguage language;
  final String liveTranscript;
  final String editableTranscript;
  final bool isEditingTranscript;
  final ProposedTransaction? pendingTransaction;
  final String? clarificationQuestion;
  final String? lastAssistantMessage;
  final String? errorMessage;
  final List<VoiceTurn> turns;
  final bool isOnline;
  final bool isPlayingAudio;
  final DateTime? confirmationExpiresAt;

  bool get hasPendingConfirmation =>
      status == VoiceStatus.confirmation && pendingTransaction != null;

  bool get isConfirmationExpired =>
      confirmationExpiresAt != null &&
      DateTime.now().isAfter(confirmationExpiresAt!);

  ConversationSession copyWith({
    String? sessionId,
    VoiceStatus? status,
    VoiceLanguage? language,
    String? liveTranscript,
    String? editableTranscript,
    bool? isEditingTranscript,
    ProposedTransaction? pendingTransaction,
    bool clearPendingTransaction = false,
    String? clarificationQuestion,
    bool clearClarificationQuestion = false,
    String? lastAssistantMessage,
    String? errorMessage,
    bool clearErrorMessage = false,
    List<VoiceTurn>? turns,
    bool? isOnline,
    bool? isPlayingAudio,
    DateTime? confirmationExpiresAt,
    bool clearConfirmationExpiry = false,
  }) {
    return ConversationSession(
      sessionId: sessionId ?? this.sessionId,
      status: status ?? this.status,
      language: language ?? this.language,
      liveTranscript: liveTranscript ?? this.liveTranscript,
      editableTranscript: editableTranscript ?? this.editableTranscript,
      isEditingTranscript: isEditingTranscript ?? this.isEditingTranscript,
      pendingTransaction: clearPendingTransaction
          ? null
          : (pendingTransaction ?? this.pendingTransaction),
      clarificationQuestion: clearClarificationQuestion
          ? null
          : (clarificationQuestion ?? this.clarificationQuestion),
      lastAssistantMessage: lastAssistantMessage ?? this.lastAssistantMessage,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      turns: turns ?? this.turns,
      isOnline: isOnline ?? this.isOnline,
      isPlayingAudio: isPlayingAudio ?? this.isPlayingAudio,
      confirmationExpiresAt: clearConfirmationExpiry
          ? null
          : (confirmationExpiresAt ?? this.confirmationExpiresAt),
    );
  }
}
