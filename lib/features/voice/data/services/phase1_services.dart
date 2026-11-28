import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../domain/models/conversation_session.dart';
import '../../domain/models/voice_intent.dart';
import '../../domain/models/voice_language.dart';
import '../../domain/services/audio_and_language_services.dart';
import '../../domain/services/intent_and_clarification_services.dart';
import '../../domain/services/speech_recognition_service.dart';
import '../../domain/services/transaction_services.dart';
import '../../domain/services/tts_and_session_services.dart';

class DefaultVoiceLanguageService implements VoiceLanguageService {
  VoiceLanguage _active = VoiceLanguage.hindi;

  @override
  VoiceLanguage get activeLanguage => _active;

  @override
  List<VoiceLanguage> get supportedLanguages => VoiceLanguage.values;

  @override
  Future<void> setLanguage(VoiceLanguage language) async {
    _active = language;
  }
}

/// Phase 1 honest STT stub.
///
/// Does NOT pretend live microphone recognition is active before Phase 2
/// (`speech_to_text`) is integrated and tested on device.
class Phase1SpeechRecognitionService implements SpeechRecognitionService {
  @override
  Future<SpeechAvailability> checkAvailability(VoiceLanguage language) async {
    return SpeechAvailability(
      isAvailable: false,
      supportedLocales: const ['te-IN', 'hi-IN', 'en-IN'],
      statusMessage:
          'Phase 1 UI Preview: Device STT (speech_to_text) will be wired in Phase 2. '
          'Use the editable transcript box below to test ${language.englishName} (${language.localeId}).',
    );
  }

  @override
  Stream<SpeechRecognitionEvent> startListening({
    required VoiceLanguage language,
  }) {
    return const Stream.empty();
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> cancelListening() async {}
}

class Phase1AudioRecordingService implements AudioRecordingService {
  @override
  bool get isSupported => false;

  @override
  Future<void> startRecording() async {}

  @override
  Future<RecordedAudio?> stopRecording() async => null;

  @override
  Future<void> cancelRecording() async {}
}

class DefaultClarificationService implements ClarificationService {
  @override
  String buildClarificationQuestion({
    required ProposedTransaction proposal,
    required VoiceLanguage language,
  }) {
    if (proposal.hasAmbiguousCustomer) {
      final name = proposal.customerName ?? 'Customer';
      return VoicePhraseDictionary.askWhichCustomer(language, name);
    }

    if (proposal.missingFields.contains('customer_name')) {
      return VoicePhraseDictionary.askCustomerName(language);
    }

    if (proposal.missingFields.contains('amount_paise')) {
      return VoicePhraseDictionary.askRepeatAmount(language);
    }

    if (proposal.missingFields.contains('quantity')) {
      final item = proposal.items.isNotEmpty ? proposal.items.first.name : 'item';
      switch (language) {
        case VoiceLanguage.telugu:
          return '$item ఎంత పరిమాణంలో (quantity) ఉందో చెప్పండి?';
        case VoiceLanguage.hindi:
          return '$item की मात्रा (कितना किलो/पीस) बताइए?';
        case VoiceLanguage.englishIndia:
          return 'You mentioned $item, but what quantity?';
      }
    }

    switch (language) {
      case VoiceLanguage.telugu:
        return 'దయచేసి స్పష్టంగా మళ్లీ చెప్పండి (ఉదా: రమేష్ కి 120 రూపాయలు ఉధార్).';
      case VoiceLanguage.hindi:
        return 'कृपया साफ बताएं, जैसे: "रमेश को 120 रुपये उधार दिया"।';
      case VoiceLanguage.englishIndia:
        return 'Could you clarify the transaction details (e.g. customer, item, and ₹ amount)?';
    }
  }

  @override
  ProposedTransaction applyClarificationAnswer({
    required ProposedTransaction proposal,
    required String answer,
    EntityCandidate? selectedCustomer,
  }) {
    var updated = proposal;

    if (selectedCustomer != null) {
      final missing = List<String>.from(updated.missingFields)
        ..remove('customer_name');
      updated = updated.copyWith(
        customerId: selectedCustomer.id,
        customerName: selectedCustomer.name,
        candidateCustomers: [selectedCustomer],
        missingFields: missing,
      );
      return updated;
    }

    final trimmed = answer.trim();
    if (trimmed.isEmpty) return updated;

    // Extract rupees if amount is missing.
    if (updated.missingFields.contains('amount_paise')) {
      final parsedPaise = _extractAmountPaise(trimmed);
      if (parsedPaise != null && parsedPaise > 0) {
        final missing = List<String>.from(updated.missingFields)
          ..remove('amount_paise');
        updated = updated.copyWith(
          amountPaise: parsedPaise,
          missingFields: missing,
        );
      }
    }

    // Extract customer name if missing.
    if (updated.missingFields.contains('customer_name')) {
      final missing = List<String>.from(updated.missingFields)
        ..remove('customer_name');
      updated = updated.copyWith(
        customerName: _capitalize(trimmed),
        customerId: 'preview-${trimmed.toLowerCase().replaceAll(' ', '-')}',
        missingFields: missing,
      );
    }

    return updated;
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

class DefaultTransactionValidationService
    implements TransactionValidationService {
  @override
  ValidationResult validate(ProposedTransaction proposal) {
    final errors = <String>[];
    final missing = List<String>.from(proposal.missingFields);

    if (proposal.intent == VoiceIntent.unknown) {
      errors.add('Intent could not be determined safely.');
    }

    if (proposal.intent.isFinancialMutation) {
      if (proposal.amountPaise == null || proposal.amountPaise! <= 0) {
        if (!missing.contains('amount_paise')) {
          missing.add('amount_paise');
        }
        errors.add('Monetary amount in paise must be greater than zero.');
      }
    }

    final needsCustomer = proposal.intent == VoiceIntent.recordCreditSale ||
        proposal.intent == VoiceIntent.recordPaymentReceived ||
        proposal.intent == VoiceIntent.checkCustomerBalance;

    if (needsCustomer &&
        (proposal.customerName == null ||
            proposal.customerName!.trim().isEmpty)) {
      if (!missing.contains('customer_name')) {
        missing.add('customer_name');
      }
      errors.add('Customer name is required for this entry.');
    }

    if (proposal.hasAmbiguousCustomer) {
      errors.add('Multiple customer accounts match this name.');
    }

    return ValidationResult(
      isValid: errors.isEmpty && missing.isEmpty,
      missingFields: missing,
      errors: errors,
    );
  }
}

class DefaultTransactionConfirmationService
    implements TransactionConfirmationService {
  static const Duration defaultConfirmationWindow = Duration(minutes: 2);

  static final Set<String> _confirmTokens = {
    'yes',
    'confirm',
    'save',
    'save it',
    'haan',
    'ha',
    'haan save karo',
    'save karo',
    'theek hai',
    'ok',
    'okay',
    'అవును',
    'సేవ్ చేయండి',
    'సేవ్',
    'हाँ',
    'सेव करो',
  };

  static final Set<String> _cancelTokens = {
    'no',
    'cancel',
    'stop',
    'nahi',
    'mat karo',
    'cancel karo',
    'వద్దు',
    'రద్దు',
    'नहीं',
    'रद्द',
  };

  @override
  bool isExplicitConfirmationPhrase(String transcript) {
    final normalized = transcript.trim().toLowerCase();
    return _confirmTokens.contains(normalized);
  }

  @override
  bool isExplicitCancellationPhrase(String transcript) {
    final normalized = transcript.trim().toLowerCase();
    return _cancelTokens.contains(normalized);
  }

  @override
  DateTime computeExpiry({DateTime? from}) {
    return (from ?? DateTime.now()).add(defaultConfirmationWindow);
  }
}

/// Phase 1 local rule-based preview intent parser.
///
/// Clearly marks results as [isFromLocalPreview = true] so users and tests
/// can exercise the multi-turn state machine while Gemini Cloud Functions
/// are wired in Phase 4.
class Phase1PreviewIntentService implements IntentUnderstandingService {
  Phase1PreviewIntentService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  // Sample shop directory only for Phase 1 duplicate-customer disambiguation preview.
  static const List<EntityCandidate> _previewDirectory = [
    EntityCandidate(
      id: 'cust-ramesh-kirana',
      name: 'Ramesh (Kirana Lane)',
      subtitle: 'Last balance: ₹240',
      outstandingPaise: 24000,
    ),
    EntityCandidate(
      id: 'cust-ramesh-dairy',
      name: 'Ramesh (Dairy Stand)',
      subtitle: 'Last balance: ₹0',
      outstandingPaise: 0,
    ),
    EntityCandidate(
      id: 'cust-suresh-1',
      name: 'Suresh',
      subtitle: 'Last balance: ₹150',
      outstandingPaise: 15000,
    ),
    EntityCandidate(
      id: 'cust-lakshmi-1',
      name: 'Lakshmi',
      subtitle: 'Last balance: ₹80',
      outstandingPaise: 8000,
    ),
  ];

  @override
  bool get isCloudBackendConnected => false;

  @override
  Future<IntentParseResult> understand(IntentRequestContext context) async {
    final text = context.transcript.trim();
    final lower = text.toLowerCase();
    final idempotencyKey = _uuid.v4();

    final intent = _detectIntent(lower, text);
    final amountPaise = _extractAmountPaise(text);
    final items = _extractItems(text);
    final customerMatch = _extractCustomer(text, lower);
    final missingFields = <String>[];

    if (intent.isFinancialMutation && amountPaise == null) {
      missingFields.add('amount_paise');
    }

    final needsCustomer = intent == VoiceIntent.recordCreditSale ||
        intent == VoiceIntent.recordPaymentReceived ||
        intent == VoiceIntent.checkCustomerBalance;

    String? customerName = customerMatch.name;
    String? customerId;
    var candidates = <EntityCandidate>[];

    if (customerName != null) {
      candidates = _previewDirectory
          .where((c) =>
              c.name.toLowerCase().contains(customerName!.toLowerCase()))
          .toList();
      if (candidates.length == 1) {
        customerId = candidates.first.id;
        customerName = candidates.first.name;
      } else if (candidates.isEmpty) {
        customerId = 'preview-${customerName.toLowerCase()}';
      }
    } else if (needsCustomer) {
      missingFields.add('customer_name');
    }

    final proposal = ProposedTransaction(
      idempotencyKey: idempotencyKey,
      intent: intent,
      language: context.language,
      transcript: text,
      customerId: customerId,
      customerName: customerName,
      items: items,
      amountPaise: amountPaise,
      missingFields: missingFields,
      candidateCustomers: candidates,
      confidence: intent == VoiceIntent.unknown ? 0.25 : 0.88,
      requiresConfirmation: intent.isFinancialMutation,
      isPreviewOnly: true,
    );

    final summary = proposal.isReadyForConfirmation
        ? VoicePhraseDictionary.confirmTransactionPrompt(
            language: context.language,
            actionLabel: intent.displayTitle,
            formattedAmount: proposal.formattedAmount,
            customerName: proposal.customerName,
          )
        : 'Prepared preview for "${intent.displayTitle}".';

    return IntentParseResult(
      proposedTransaction: proposal,
      userFacingResponse: summary,
      isFromLocalPreview: true,
    );
  }

  VoiceIntent _detectIntent(String lower, String original) {
    if (lower.contains('udhaar') ||
        lower.contains('udhar') ||
        lower.contains('credit') ||
        original.contains('ఉధార్') ||
        original.contains('उधार')) {
      if (lower.contains('kitna') ||
          lower.contains('balance') ||
          lower.contains('entha') ||
          original.contains('ఎంత')) {
        return VoiceIntent.checkCustomerBalance;
      }
      return VoiceIntent.recordCreditSale;
    }

    if (lower.contains('paid') ||
        lower.contains('diye') ||
        lower.contains('diya hai') ||
        lower.contains('received') ||
        lower.contains('payment') ||
        original.contains('ఇచ్చారు') ||
        original.contains('दिए')) {
      return VoiceIntent.recordPaymentReceived;
    }

    if (lower.contains('expense') ||
        lower.contains('kharcha') ||
        lower.contains('transport') ||
        original.contains('ఖర్చు') ||
        original.contains('खर्च')) {
      return VoiceIntent.recordExpense;
    }

    if (lower.contains('purchase') ||
        lower.contains('kharida') ||
        lower.contains('supplier')) {
      return VoiceIntent.recordPurchase;
    }

    if (lower.contains('low stock') || lower.contains('kam ho')) {
      return VoiceIntent.checkLowStock;
    }

    if (lower.contains('stock')) {
      return VoiceIntent.checkStock;
    }

    if (lower.contains('today') && lower.contains('sale') ||
        lower.contains('aaj ki total sale')) {
      return VoiceIntent.checkTodaySales;
    }

    if (lower.contains('sale') ||
        lower.contains('becha') ||
        original.contains('అమ్మకం') ||
        original.contains('सेल')) {
      return VoiceIntent.recordSale;
    }

    if (_extractAmountPaise(original) != null) {
      return VoiceIntent.recordSale;
    }

    return VoiceIntent.unknown;
  }

  List<TransactionItem> _extractItems(String text) {
    final regex = RegExp(
      r'(\d+(?:\.\d+)?)\s*(kg|kilo|g|gram|litre|liter|l|pack|packet|pcs|piece|కేజీ|కిలో|किलो)\s+([a-zA-Z\u0900-\u097F\u0C00-\u0C7F]+)',
      caseSensitive: false,
    );
    final match = regex.firstMatch(text);
    if (match == null) return const [];
    final qty = double.tryParse(match.group(1) ?? '');
    final unit = match.group(2);
    final itemName = match.group(3) ?? 'Item';
    return [TransactionItem(name: itemName, quantity: qty, unit: unit)];
  }

  _CustomerMatch _extractCustomer(String text, String lower) {
    const knownNames = ['ramesh', 'suresh', 'lakshmi', 'mahesh', 'anita'];
    for (final name in knownNames) {
      if (lower.contains(name)) {
        return _CustomerMatch(name[0].toUpperCase() + name.substring(1));
      }
    }
    if (text.contains('రమేష్') || text.contains('रमेश')) {
      return const _CustomerMatch('Ramesh');
    }
    if (text.contains('సురేష్') || text.contains('सुरेश')) {
      return const _CustomerMatch('Suresh');
    }
    return const _CustomerMatch(null);
  }
}

class _CustomerMatch {
  const _CustomerMatch(this.name);
  final String? name;
}

int? _extractAmountPaise(String text) {
  final rupeeFirst = RegExp(r'(?:₹|rs\.?|inr)\s*(\d+(?:\.\d{1,2})?)',
      caseSensitive: false);
  final unitAfter = RegExp(
    r'(\d+(?:\.\d{1,2})?)\s*(?:rupees|rupaye|rs\.?|inr|రూపాయలు|रुपये|रुपए)',
    caseSensitive: false,
  );

  final match = rupeeFirst.firstMatch(text) ?? unitAfter.firstMatch(text);
  final raw = match?.group(1) ?? RegExp(r'\b(\d{2,6})\b').firstMatch(text)?.group(1);
  if (raw == null) return null;

  final parts = raw.split('.');
  final rupees = int.tryParse(parts[0]);
  if (rupees == null) return null;
  var paise = 0;
  if (parts.length > 1) {
    final frac = parts[1].padRight(2, '0').substring(0, 2);
    paise = int.tryParse(frac) ?? 0;
  }
  return rupees * 100 + paise;
}

/// Phase 1 local preview repository with idempotency protection.
///
/// Clearly marks receipts as `isCloudPersisted: false` so the UI never pretends
/// Firebase Firestore writes occurred before Phase 6.
class Phase1PreviewFinancialRepository
    implements FinancialTransactionRepository {
  final Map<String, TransactionCommitReceipt> _committedByKey = {};

  @override
  bool get isCloudPersistenceReady => false;

  @override
  Future<TransactionCommitReceipt> commitConfirmedTransaction(
    ProposedTransaction transaction,
  ) async {
    final existing = _committedByKey[transaction.idempotencyKey];
    if (existing != null) {
      return existing;
    }

    final receipt = TransactionCommitReceipt(
      transactionId:
          'preview-${transaction.idempotencyKey.substring(0, 8)}',
      idempotencyKey: transaction.idempotencyKey,
      committedAt: DateTime.now(),
      isCloudPersisted: false,
      message: VoicePhraseDictionary.previewSavedMessage(
        language: transaction.language,
        formattedAmount: transaction.formattedAmount,
        customerName: transaction.customerName,
      ),
    );
    _committedByKey[transaction.idempotencyKey] = receipt;
    return receipt;
  }
}

class Phase1TextToSpeechService implements TextToSpeechService {
  @override
  Future<TtsAvailability> checkAvailability(VoiceLanguage language) async {
    return const TtsAvailability(
      isReady: false,
      providerName: 'Phase 1 Silent Preview',
      message:
          'TTS playback (flutter_tts & Google Cloud TTS) will be wired in Phase 7.',
    );
  }

  @override
  Future<void> speak({
    required String text,
    required VoiceLanguage language,
  }) async {}

  @override
  Future<void> stop() async {}
}

class InMemoryVoiceSessionRepository implements VoiceSessionRepository {
  ConversationSession? _latest;

  @override
  Future<ConversationSession?> loadLatestSession() async => _latest;

  @override
  Future<void> saveSessionSnapshot(ConversationSession session) async {
    _latest = session;
  }
}

