import '../models/voice_intent.dart';

class ValidationResult {
  const ValidationResult({
    required this.isValid,
    this.missingFields = const [],
    this.errors = const [],
  });

  final bool isValid;
  final List<String> missingFields;
  final List<String> errors;
}

/// Validates AI-extracted transaction proposals before showing confirmation or committing.
abstract class TransactionValidationService {
  ValidationResult validate(ProposedTransaction proposal);
}

/// Coordinates explicit user confirmation and guards against accidental auto-commits.
abstract class TransactionConfirmationService {
  bool isExplicitConfirmationPhrase(String transcript);

  bool isExplicitCancellationPhrase(String transcript);

  DateTime computeExpiry({DateTime? from});
}

class TransactionCommitReceipt {
  const TransactionCommitReceipt({
    required this.transactionId,
    required this.idempotencyKey,
    required this.committedAt,
    required this.isCloudPersisted,
    required this.message,
  });

  final String transactionId;
  final String idempotencyKey;
  final DateTime committedAt;
  final bool isCloudPersisted;
  final String message;
}

/// Repository abstraction for trusted Cloud Function / Firestore financial writes.
abstract class FinancialTransactionRepository {
  bool get isCloudPersistenceReady;

  Future<TransactionCommitReceipt> commitConfirmedTransaction(
    ProposedTransaction transaction,
  );
}

