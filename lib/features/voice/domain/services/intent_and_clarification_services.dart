import '../models/voice_intent.dart';
import '../models/voice_language.dart';

class IntentRequestContext {
  const IntentRequestContext({
    required this.transcript,
    required this.language,
    required this.sessionId,
    this.pendingTransaction,
    this.shopId,
    this.customerCandidates = const [],
  });

  final String transcript;
  final VoiceLanguage language;
  final String sessionId;
  final ProposedTransaction? pendingTransaction;
  final String? shopId;
  final List<EntityCandidate> customerCandidates;
}

/// Provider abstraction for Gemini Cloud Function intent parsing (Phase 4).
abstract class IntentUnderstandingService {
  bool get isCloudBackendConnected;

  Future<IntentParseResult> understand(IntentRequestContext context);
}

/// Generates safe, non-speculative clarification prompts when fields are missing.
abstract class ClarificationService {
  String buildClarificationQuestion({
    required ProposedTransaction proposal,
    required VoiceLanguage language,
  });

  ProposedTransaction applyClarificationAnswer({
    required ProposedTransaction proposal,
    required String answer,
    EntityCandidate? selectedCustomer,
  });
}

