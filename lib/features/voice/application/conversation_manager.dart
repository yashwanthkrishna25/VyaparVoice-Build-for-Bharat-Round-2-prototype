import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../data/repositories/shop_repository.dart' as shop_repo;
import '../data/services/device_voice_services.dart';
import '../data/services/phase1_services.dart';
import '../domain/models/conversation_session.dart';
import '../domain/models/voice_intent.dart';
import '../domain/models/voice_language.dart';
import '../domain/models/voice_status.dart';
import '../domain/services/audio_and_language_services.dart';
import '../domain/services/intent_and_clarification_services.dart';
import '../domain/services/speech_recognition_service.dart';
import '../domain/services/transaction_services.dart';
import '../domain/services/tts_and_session_services.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => ref.watch(shop_repo.appConfigProvider),
);

final voiceLanguageServiceProvider = Provider<VoiceLanguageService>(
  (ref) => DefaultVoiceLanguageService(),
);

final speechRecognitionServiceProvider = Provider<SpeechRecognitionService>(
  (ref) => DeviceSpeechRecognitionService(),
);

final audioRecordingServiceProvider = Provider<AudioRecordingService>(
  (ref) => Phase1AudioRecordingService(),
);

final intentUnderstandingServiceProvider = Provider<IntentUnderstandingService>(
  (ref) => ShopConnectedIntentService(ref),
);

final clarificationServiceProvider = Provider<ClarificationService>(
  (ref) => DefaultClarificationService(),
);

final transactionValidationServiceProvider =
    Provider<TransactionValidationService>(
      (ref) => DefaultTransactionValidationService(),
    );

final transactionConfirmationServiceProvider =
    Provider<TransactionConfirmationService>(
      (ref) => DefaultTransactionConfirmationService(),
    );

final financialTransactionRepositoryProvider =
    Provider<FinancialTransactionRepository>(
      (ref) => ShopConnectedFinancialRepository(ref),
    );

final textToSpeechServiceProvider = Provider<TextToSpeechService>(
  (ref) => DeviceTextToSpeechService(),
);

final voiceSessionRepositoryProvider = Provider<VoiceSessionRepository>(
  (ref) => InMemoryVoiceSessionRepository(),
);

class AutoSpeakNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() => state = !state;
  void setEnabled(bool enabled) => state = enabled;
}

final autoSpeakEnabledProvider = NotifierProvider<AutoSpeakNotifier, bool>(
  AutoSpeakNotifier.new,
);

final conversationManagerProvider =
    NotifierProvider<ConversationManager, ConversationSession>(
      ConversationManager.new,
    );

/// Bounded conversation state machine coordinating speech, clarification,
/// explicit financial confirmation, and honest readiness/offline handling.
class ConversationManager extends Notifier<ConversationSession> {
  static const int maxTurns = 30;
  final Uuid _uuid = const Uuid();
  StreamSubscription<SpeechRecognitionEvent>? _speechSub;
  bool _submittedThisListen = false;

  @override
  ConversationSession build() {
    ref.onDispose(() {
      _speechSub?.cancel();
    });
    ref.listen<String>(
      shop_repo.shopControllerProvider.select(
        (s) => s.db.preferredLanguageLocale,
      ),
      (_, nextLocale) {
        final nextLang = VoiceLanguage.fromLocale(nextLocale);
        if (state.language != nextLang) {
          state = state.copyWith(language: nextLang, clearErrorMessage: true);
        }
      },
    );
    final shopLocale = ref
        .read(shop_repo.shopControllerProvider)
        .db
        .preferredLanguageLocale;
    final language = VoiceLanguage.fromLocale(shopLocale);
    return ConversationSession.initial(
      sessionId: _uuid.v4(),
      language: language,
      isOnline: true,
    );
  }

  Future<void> setLanguage(VoiceLanguage language) async {
    await ref.read(voiceLanguageServiceProvider).setLanguage(language);
    state = state.copyWith(language: language, clearErrorMessage: true);
    await _persistSession();
  }

  void setOnlineStatus(bool isOnline) {
    if (state.isOnline == isOnline) return;
    if (!isOnline) {
      state = state.copyWith(
        isOnline: false,
        status: VoiceStatus.offline,
        lastAssistantMessage: VoicePhraseDictionary.offlineBanner(
          state.language,
        ),
      );
    } else {
      final restoredStatus = state.pendingTransaction != null
          ? (state.pendingTransaction!.isReadyForConfirmation
                ? VoiceStatus.confirmation
                : VoiceStatus.clarification)
          : VoiceStatus.idle;
      state = state.copyWith(
        isOnline: true,
        status: restoredStatus,
        clearErrorMessage: true,
      );
    }
  }

  Future<void> toggleListening() async {
    if (state.status == VoiceStatus.listening) {
      await stopListening();
      return;
    }

    // Stop any spoken TTS before opening microphone to avoid self-echo.
    await ref.read(textToSpeechServiceProvider).stop();

    final stt = ref.read(speechRecognitionServiceProvider);
    final availability = await stt.checkAvailability(state.language);

    if (!availability.isAvailable) {
      final msg =
          availability.statusMessage ??
          'Microphone / speech recognition unavailable. Allow mic permission in Chrome or type below.';
      state = state.copyWith(
        status: VoiceStatus.error,
        liveTranscript: '',
        errorMessage: msg,
        lastAssistantMessage: msg,
      );
      return;
    }

    _submittedThisListen = false;
    state = state.copyWith(
      status: VoiceStatus.listening,
      liveTranscript: '',
      clearErrorMessage: true,
    );

    await _speechSub?.cancel();
    _speechSub = stt
        .startListening(language: state.language)
        .listen(
          (event) {
            if (_submittedThisListen) return;
            state = state.copyWith(
              liveTranscript: event.transcript,
              editableTranscript: event.transcript,
            );
            if (event.isFinal && event.transcript.trim().isNotEmpty) {
              _submittedThisListen = true;
              final spoken = event.transcript.trim();
              state = state.copyWith(
                liveTranscript: '',
                editableTranscript: '',
              );
              _speechSub?.cancel();
              submitTranscript(spoken);
            }
          },
          onError: (Object error) {
            if (_submittedThisListen) return;
            state = state.copyWith(
              status: VoiceStatus.error,
              errorMessage: error.toString(),
            );
          },
          onDone: () {
            if (_submittedThisListen) return;
            if (state.status == VoiceStatus.listening) {
              final pendingSpeech = state.liveTranscript.trim();
              if (pendingSpeech.isNotEmpty) {
                _submittedThisListen = true;
                state = state.copyWith(
                  liveTranscript: '',
                  editableTranscript: '',
                );
                submitTranscript(pendingSpeech);
              } else {
                state = state.copyWith(
                  status: state.isOnline
                      ? VoiceStatus.idle
                      : VoiceStatus.offline,
                );
              }
            }
          },
        );
  }

  Future<void> stopListening() async {
    final captured = state.liveTranscript.trim();
    final alreadySubmitted = _submittedThisListen;
    _submittedThisListen = true;
    await _speechSub?.cancel();
    await ref.read(speechRecognitionServiceProvider).stopListening();
    if (!alreadySubmitted &&
        captured.isNotEmpty &&
        state.status == VoiceStatus.listening) {
      state = state.copyWith(liveTranscript: '', editableTranscript: '');
      await submitTranscript(captured);
      return;
    }
    final nextStatus = state.pendingTransaction != null
        ? (state.pendingTransaction!.isReadyForConfirmation
              ? VoiceStatus.confirmation
              : VoiceStatus.clarification)
        : (state.isOnline ? VoiceStatus.idle : VoiceStatus.offline);
    state = state.copyWith(status: nextStatus);
  }

  Future<void> cancelListening() async {
    await ref.read(speechRecognitionServiceProvider).cancelListening();
    await _speechSub?.cancel();
    state = state.copyWith(
      status: state.isOnline ? VoiceStatus.idle : VoiceStatus.offline,
      liveTranscript: '',
    );
  }

  void updateEditableTranscript(String value) {
    state = state.copyWith(editableTranscript: value);
  }

  void setTranscriptEditMode(bool editing) {
    state = state.copyWith(isEditingTranscript: editing);
  }

  Future<void> submitTranscript(String rawText, {bool isEdited = false}) async {
    final text = rawText.trim();
    if (text.isEmpty) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: 'Please speak or enter a transcript first.',
      );
      return;
    }

    final confirmSvc = ref.read(transactionConfirmationServiceProvider);

    // Guard: if awaiting explicit confirmation, only explicit confirmation or
    // cancellation phrases act on the pending entry.
    if (state.status == VoiceStatus.confirmation &&
        state.pendingTransaction != null) {
      if (state.isConfirmationExpired) {
        await _expireConfirmation();
        return;
      }
      if (confirmSvc.isExplicitConfirmationPhrase(text)) {
        _appendTurn(TurnSpeaker.user, text, isEdited: isEdited);
        await confirmPendingTransaction();
        return;
      }
      if (confirmSvc.isExplicitCancellationPhrase(text)) {
        _appendTurn(TurnSpeaker.user, text, isEdited: isEdited);
        await cancelPendingTransaction();
        return;
      }
    }

    final previousPending = state.pendingTransaction;
    final wasAwaitingConfirmation = state.status == VoiceStatus.confirmation;

    _appendTurn(
      TurnSpeaker.user,
      text,
      isEdited: isEdited,
      badgeText: isEdited ? 'Edited' : null,
    );

    state = state.copyWith(
      status: VoiceStatus.processing,
      liveTranscript: text,
      editableTranscript: '',
      isEditingTranscript: false,
      clearErrorMessage: true,
    );

    // Handle active clarification follow-up only when we have a known intent
    // missing specific fields — unless the user spoke a clear new query/command
    // (such as "how much today sales" or "balance"), in which case run it cleanly.
    if (state.pendingTransaction != null &&
        state.clarificationQuestion != null &&
        state.pendingTransaction!.intent != VoiceIntent.unknown &&
        !state.pendingTransaction!.isReadyForConfirmation) {
      final probeResult = await ref
          .read(intentUnderstandingServiceProvider)
          .understand(
            IntentRequestContext(
              transcript: text,
              language: state.language,
              sessionId: state.sessionId,
              pendingTransaction: previousPending,
            ),
          );
      final isFreshCompleteIntent =
          probeResult.proposedTransaction.intent != VoiceIntent.unknown &&
          probeResult.proposedTransaction.intent !=
              state.pendingTransaction!.intent &&
          (!probeResult.proposedTransaction.intent.isFinancialMutation ||
              probeResult.proposedTransaction.isReadyForConfirmation);
      if (isFreshCompleteIntent) {
        await _evaluateProposal(
          probeResult.proposedTransaction,
          assistantHint: probeResult.userFacingResponse,
        );
        return;
      }

      final updatedProposal = ref
          .read(clarificationServiceProvider)
          .applyClarificationAnswer(
            proposal: state.pendingTransaction!,
            answer: text,
          );
      await _evaluateProposal(updatedProposal);
      return;
    }

    try {
      final intentSvc = ref.read(intentUnderstandingServiceProvider);
      final result = await intentSvc.understand(
        IntentRequestContext(
          transcript: text,
          language: state.language,
          sessionId: state.sessionId,
          pendingTransaction: previousPending,
        ),
      );

      // If awaiting explicit confirmation and the utterance isn't a clear new
      // transaction, keep the pending confirmation safe and remind the user.
      if (wasAwaitingConfirmation &&
          previousPending != null &&
          result.proposedTransaction.intent == VoiceIntent.unknown) {
        const reminder =
            'Pending entry is waiting. Tap Confirm or Cancel, or say "Haan, save karo" / "Cancel".';
        _appendTurn(
          TurnSpeaker.assistant,
          reminder,
          badgeText: 'Confirm or Cancel',
        );
        state = state.copyWith(
          status: VoiceStatus.confirmation,
          pendingTransaction: previousPending,
          lastAssistantMessage: reminder,
        );
        await _persistSession();
        return;
      }

      await _evaluateProposal(
        result.proposedTransaction,
        assistantHint: result.userFacingResponse,
      );
    } catch (error) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: 'Unable to understand request: $error',
      );
    }
  }

  Future<void> selectCustomerCandidate(EntityCandidate candidate) async {
    final pending = state.pendingTransaction;
    if (pending == null) return;

    _appendTurn(TurnSpeaker.user, candidate.name, badgeText: 'Selected');
    final updated = ref
        .read(clarificationServiceProvider)
        .applyClarificationAnswer(
          proposal: pending,
          answer: candidate.name,
          selectedCustomer: candidate,
        );
    await _evaluateProposal(updated);
  }

  Future<void> _evaluateProposal(
    ProposedTransaction proposal, {
    String? assistantHint,
  }) async {
    final validator = ref.read(transactionValidationServiceProvider);
    final validation = validator.validate(proposal);

    if (!validation.isValid) {
      final normalizedProposal = proposal.copyWith(
        missingFields: validation.missingFields,
      );
      final question = ref
          .read(clarificationServiceProvider)
          .buildClarificationQuestion(
            proposal: normalizedProposal,
            language: state.language,
          );

      _appendTurn(TurnSpeaker.assistant, question, badgeText: 'Clarification');
      state = state.copyWith(
        status: VoiceStatus.clarification,
        pendingTransaction: normalizedProposal,
        clarificationQuestion: question,
        lastAssistantMessage: question,
        clearConfirmationExpiry: true,
      );
      await _persistSession();
      unawaited(_autoSpeakIfReady(question));
      return;
    }

    if (!proposal.intent.isFinancialMutation) {
      final infoMsg =
          assistantHint ??
          'Query "${proposal.intent.displayTitle}" recognized. Open or create a shop to read live shop figures.';
      _appendTurn(TurnSpeaker.assistant, infoMsg, badgeText: 'Shop Query');
      state = state.copyWith(
        status: VoiceStatus.success,
        clearPendingTransaction: true,
        clearClarificationQuestion: true,
        lastAssistantMessage: infoMsg,
        clearConfirmationExpiry: true,
      );
      await _persistSession();
      unawaited(_autoSpeakIfReady(infoMsg));
      return;
    }

    final confirmPrompt =
        (proposal.actionSummary != null && proposal.actionSummary!.isNotEmpty)
        ? proposal.actionSummary!
        : VoicePhraseDictionary.confirmTransactionPrompt(
            language: state.language,
            actionLabel: proposal.intent.displayTitle,
            formattedAmount: proposal.formattedAmount,
            customerName: proposal.customerName,
          );
    final expiresAt = ref
        .read(transactionConfirmationServiceProvider)
        .computeExpiry();

    _appendTurn(
      TurnSpeaker.assistant,
      confirmPrompt,
      badgeText: 'Awaiting Confirmation',
    );

    state = state.copyWith(
      status: VoiceStatus.confirmation,
      pendingTransaction: proposal.copyWith(expiresAt: expiresAt),
      clearClarificationQuestion: true,
      lastAssistantMessage: confirmPrompt,
      confirmationExpiresAt: expiresAt,
    );
    await _persistSession();
    unawaited(_autoSpeakIfReady(confirmPrompt));
  }

  Future<void> confirmPendingTransaction() async {
    final pending = state.pendingTransaction;
    if (pending == null) return;

    if (state.isConfirmationExpired) {
      await _expireConfirmation();
      return;
    }

    if (!state.isOnline) {
      final msg = VoicePhraseDictionary.offlineBanner(state.language);
      state = state.copyWith(
        status: VoiceStatus.offline,
        errorMessage: msg,
        lastAssistantMessage: msg,
      );
      return;
    }

    final validation = ref
        .read(transactionValidationServiceProvider)
        .validate(pending);
    if (!validation.isValid) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: validation.errors.join(' '),
      );
      return;
    }

    state = state.copyWith(status: VoiceStatus.saving, clearErrorMessage: true);

    try {
      final receipt = await ref
          .read(financialTransactionRepositoryProvider)
          .commitConfirmedTransaction(pending);

      _appendTurn(
        TurnSpeaker.assistant,
        receipt.message,
        badgeText: receipt.isCloudPersisted
            ? 'Cloud Saved'
            : (pending.isPreviewOnly ? 'Demo Preview' : 'Saved Locally'),
      );

      state = state.copyWith(
        status: VoiceStatus.success,
        clearPendingTransaction: true,
        clearClarificationQuestion: true,
        lastAssistantMessage: receipt.message,
        clearConfirmationExpiry: true,
      );
      await _persistSession();
      unawaited(_autoSpeakIfReady(receipt.message));
    } catch (error) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: 'Failed to prepare/save transaction: $error',
      );
    }
  }

  Future<void> cancelPendingTransaction() async {
    final msg = VoicePhraseDictionary.cancelledMessage(state.language);
    _appendTurn(TurnSpeaker.assistant, msg, badgeText: 'Cancelled');
    state = state.copyWith(
      status: state.isOnline ? VoiceStatus.idle : VoiceStatus.offline,
      clearPendingTransaction: true,
      clearClarificationQuestion: true,
      lastAssistantMessage: msg,
      clearConfirmationExpiry: true,
      clearErrorMessage: true,
    );
    await _persistSession();
  }

  Future<void> _expireConfirmation() async {
    const msg =
        'Confirmation timed out for safety. Please review or speak again.';
    _appendTurn(TurnSpeaker.system, msg, badgeText: 'Expired');
    state = state.copyWith(
      status: state.isOnline ? VoiceStatus.idle : VoiceStatus.offline,
      clearPendingTransaction: true,
      clearClarificationQuestion: true,
      lastAssistantMessage: msg,
      clearConfirmationExpiry: true,
    );
    await _persistSession();
  }

  Future<void> speakAnnouncement(String message) => _autoSpeakIfReady(message);

  Future<void> _autoSpeakIfReady(String message) async {
    if (!ref.read(autoSpeakEnabledProvider) || message.trim().isEmpty) return;
    try {
      final tts = ref.read(textToSpeechServiceProvider);
      final availability = await tts.checkAvailability(state.language);
      if (!availability.isReady) return;
      await tts.speak(text: message, language: state.language);
    } catch (_) {
      // Auto-speak is best-effort and must never disrupt UI state.
    }
  }

  Future<void> replayLastResponse() async {
    final message = state.lastAssistantMessage;
    if (message == null || message.isEmpty) return;

    final tts = ref.read(textToSpeechServiceProvider);
    final availability = await tts.checkAvailability(state.language);
    if (!availability.isReady) {
      state = state.copyWith(errorMessage: availability.message);
      return;
    }

    state = state.copyWith(isPlayingAudio: true);
    try {
      await tts.speak(text: message, language: state.language);
    } finally {
      state = state.copyWith(isPlayingAudio: false);
    }
  }

  void resetToIdle() {
    state = state.copyWith(
      status: state.isOnline ? VoiceStatus.idle : VoiceStatus.offline,
      clearErrorMessage: true,
    );
  }

  void _appendTurn(
    TurnSpeaker speaker,
    String text, {
    bool isEdited = false,
    String? badgeText,
  }) {
    final nextTurns = [
      ...state.turns,
      VoiceTurn(
        id: _uuid.v4(),
        speaker: speaker,
        text: text,
        timestamp: DateTime.now(),
        language: state.language,
        isEdited: isEdited,
        badgeText: badgeText,
      ),
    ];
    final bounded = nextTurns.length > maxTurns
        ? nextTurns.sublist(nextTurns.length - maxTurns)
        : nextTurns;
    state = state.copyWith(turns: bounded);
  }

  Future<void> _persistSession() async {
    await ref.read(voiceSessionRepositoryProvider).saveSessionSnapshot(state);
  }
}
