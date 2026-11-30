import 'voice_language.dart';

/// All supported typed business intents for VyaparVoice.
enum VoiceIntent {
  recordSale('RECORD_SALE', 'Cash Sale', true),
  recordCreditSale('RECORD_CREDIT_SALE', 'Udhaar / Credit Sale', true),
  recordPurchase('RECORD_PURCHASE', 'Stock Purchase', true),
  updateProductPrice('UPDATE_PRODUCT_PRICE', 'Update Price', true),
  updateProductStock('UPDATE_PRODUCT_STOCK', 'Update Stock', true),
  recordExpense('RECORD_EXPENSE', 'Shop Expense', true),
  recordPaymentReceived('RECORD_PAYMENT_RECEIVED', 'Payment Received', true),
  recordSupplierPayment('RECORD_SUPPLIER_PAYMENT', 'Supplier Payment', true),
  checkCustomerBalance('CHECK_CUSTOMER_BALANCE', 'Customer Balance', false),
  checkSupplierBalance('CHECK_SUPPLIER_BALANCE', 'Supplier Balance', false),
  checkTodaySales('CHECK_TODAY_SALES', "Today's Sales", false),
  checkStock('CHECK_STOCK', 'Check Stock', false),
  checkLowStock('CHECK_LOW_STOCK', 'Low Stock Alert', false),
  checkExpenses('CHECK_EXPENSES', 'Expenses Summary', false),
  checkProfit('CHECK_PROFIT', 'Profit Summary', false),
  showTransactionHistory(
    'SHOW_TRANSACTION_HISTORY',
    'Transaction History',
    false,
  ),
  unknown('UNKNOWN', 'Unclear Request', false);

  const VoiceIntent(this.wireName, this.displayTitle, this.isFinancialMutation);

  final String wireName;
  final String displayTitle;
  final bool isFinancialMutation;

  bool get requiresRupeeAmount =>
      isFinancialMutation && this != VoiceIntent.updateProductStock;

  static VoiceIntent fromWireName(String value) {
    final normalized = value.trim().toUpperCase();
    const aliases = <String, VoiceIntent>{
      'CREATE_SALE': VoiceIntent.recordSale,
      'CREATE_CREDIT_SALE': VoiceIntent.recordCreditSale,
      'RECEIVE_CUSTOMER_PAYMENT': VoiceIntent.recordPaymentReceived,
      'CREATE_EXPENSE': VoiceIntent.recordExpense,
      'CREATE_PURCHASE': VoiceIntent.recordPurchase,
      'UPDATE_STOCK': VoiceIntent.updateProductStock,
      'ADD_STOCK': VoiceIntent.updateProductStock,
      'UPDATE_PRICE': VoiceIntent.updateProductPrice,
      'GET_CUSTOMER_BALANCE': VoiceIntent.checkCustomerBalance,
      'GET_DAILY_SALES': VoiceIntent.checkTodaySales,
      'GET_STOCK_STATUS': VoiceIntent.checkStock,
      'UNKNOWN_INTENT': VoiceIntent.unknown,
    };
    if (aliases.containsKey(normalized)) {
      return aliases[normalized]!;
    }
    return VoiceIntent.values.firstWhere(
      (intent) => intent.wireName == normalized,
      orElse: () => VoiceIntent.unknown,
    );
  }
}

/// Formats integer paise safely without floating-point arithmetic.
String formatInrFromPaise(int amountPaise) {
  final isNegative = amountPaise < 0;
  final absPaise = amountPaise.abs();
  final rupees = absPaise ~/ 100;
  final paise = absPaise % 100;
  final rupeesFormatted = _formatIndianDigits(rupees);
  final prefix = isNegative ? '-₹' : '₹';
  if (paise == 0) {
    return '$prefix$rupeesFormatted';
  }
  final paiseStr = paise.toString().padLeft(2, '0');
  return '$prefix$rupeesFormatted.$paiseStr';
}

String _formatIndianDigits(int value) {
  final str = value.toString();
  if (str.length <= 3) return str;
  final lastThree = str.substring(str.length - 3);
  final rest = str.substring(0, str.length - 3);
  final buffer = StringBuffer();
  for (var i = 0; i < rest.length; i++) {
    buffer.write(rest[i]);
    final remaining = rest.length - 1 - i;
    if (remaining > 0 && remaining % 2 == 0) {
      buffer.write(',');
    }
  }
  return '${buffer.toString()},$lastThree';
}

/// Line item extracted from natural speech.
class TransactionItem {
  const TransactionItem({required this.name, this.quantity, this.unit});

  final String name;
  final double? quantity;
  final String? unit;

  String get formattedQuantity {
    if (quantity == null) return '';
    final qText = quantity! == quantity!.roundToDouble()
        ? quantity!.toInt().toString()
        : quantity!.toString();
    if (unit == null || unit!.isEmpty) return qText;
    return '$qText $unit';
  }
}

/// Candidate customer or supplier record for disambiguation.
class EntityCandidate {
  const EntityCandidate({
    required this.id,
    required this.name,
    required this.subtitle,
    this.outstandingPaise = 0,
  });

  final String id;
  final String name;
  final String subtitle;
  final int outstandingPaise;
}

/// Structured financial or query proposal prepared by AI and validated in app/backend.
///
/// Uses integer [amountPaise] for all monetary amounts.
class ProposedTransaction {
  const ProposedTransaction({
    required this.idempotencyKey,
    required this.intent,
    required this.language,
    required this.transcript,
    this.customerId,
    this.customerName,
    this.supplierName,
    this.items = const [],
    this.amountPaise,
    this.missingFields = const [],
    this.candidateCustomers = const [],
    this.confidence,
    this.requiresConfirmation = true,
    this.isPreviewOnly = true,
    this.expiresAt,
    this.actionSummary,
  });

  final String idempotencyKey;
  final VoiceIntent intent;
  final VoiceLanguage language;
  final String transcript;
  final String? customerId;
  final String? customerName;
  final String? supplierName;
  final List<TransactionItem> items;
  final int? amountPaise;
  final List<String> missingFields;
  final List<EntityCandidate> candidateCustomers;
  final double? confidence;
  final bool requiresConfirmation;
  final bool isPreviewOnly;
  final DateTime? expiresAt;
  final String? actionSummary;

  bool get hasMissingFields => missingFields.isNotEmpty;
  bool get hasAmbiguousCustomer =>
      candidateCustomers.length > 1 && customerId == null;
  bool get isReadyForConfirmation =>
      intent != VoiceIntent.unknown &&
      !hasMissingFields &&
      !hasAmbiguousCustomer &&
      (!intent.requiresRupeeAmount ||
          (amountPaise != null && amountPaise! > 0));

  String get formattedAmount {
    if (amountPaise != null) return formatInrFromPaise(amountPaise!);
    if (intent == VoiceIntent.updateProductStock && items.isNotEmpty) {
      final qty = items.first.formattedQuantity;
      return qty.isNotEmpty ? qty : 'Stock Update';
    }
    return 'Amount pending';
  }

  ProposedTransaction copyWith({
    String? idempotencyKey,
    VoiceIntent? intent,
    VoiceLanguage? language,
    String? transcript,
    String? customerId,
    String? customerName,
    String? supplierName,
    List<TransactionItem>? items,
    int? amountPaise,
    List<String>? missingFields,
    List<EntityCandidate>? candidateCustomers,
    double? confidence,
    bool? requiresConfirmation,
    bool? isPreviewOnly,
    DateTime? expiresAt,
    String? actionSummary,
  }) {
    return ProposedTransaction(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      intent: intent ?? this.intent,
      language: language ?? this.language,
      transcript: transcript ?? this.transcript,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      supplierName: supplierName ?? this.supplierName,
      items: items ?? this.items,
      amountPaise: amountPaise ?? this.amountPaise,
      missingFields: missingFields ?? this.missingFields,
      candidateCustomers: candidateCustomers ?? this.candidateCustomers,
      confidence: confidence ?? this.confidence,
      requiresConfirmation: requiresConfirmation ?? this.requiresConfirmation,
      isPreviewOnly: isPreviewOnly ?? this.isPreviewOnly,
      expiresAt: expiresAt ?? this.expiresAt,
      actionSummary: actionSummary ?? this.actionSummary,
    );
  }
}

/// Output from [IntentUnderstandingService] before validation.
class IntentParseResult {
  const IntentParseResult({
    required this.proposedTransaction,
    required this.userFacingResponse,
    this.clarificationQuestion,
    this.isFromLocalPreview = true,
  });

  final ProposedTransaction proposedTransaction;
  final String userFacingResponse;
  final String? clarificationQuestion;
  final bool isFromLocalPreview;
}
