import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../../data/models/shop_models.dart';
import '../../../../data/repositories/shop_repository.dart';
import '../../../../data/services/firebase_cloud_service.dart';
import '../../domain/models/voice_intent.dart';
import '../../domain/models/voice_language.dart';
import '../../domain/services/intent_and_clarification_services.dart';
import '../../domain/services/speech_recognition_service.dart';
import '../../domain/services/transaction_services.dart';
import '../../domain/services/tts_and_session_services.dart';
import 'phase1_services.dart';

/// Device STT implementation backed by `speech_to_text` with fast startup,
/// session-scoped status handling, and end-of-speech debouncing so spoken
/// Indian-language commands are captured cleanly on the first tap.
class DeviceSpeechRecognitionService implements SpeechRecognitionService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _initialized = false;
  StreamController<SpeechRecognitionEvent>? _controller;
  int _sessionSeq = 0;
  String _lastTranscript = '';
  bool _emittedFinal = false;
  Timer? _endDebounce;

  Future<bool> _ensureInitialized() async {
    if (_initialized) return true;
    _initialized = await _speech.initialize(
      onStatus: (status) {
        final activeSeq = _sessionSeq;
        if (status == 'done' || status == 'notListening') {
          _endDebounce?.cancel();
          _endDebounce = Timer(const Duration(milliseconds: 260), () {
            if (activeSeq != _sessionSeq) return;
            if (!_emittedFinal &&
                _lastTranscript.trim().isNotEmpty &&
                !(_controller?.isClosed ?? true)) {
              _emittedFinal = true;
              _controller!.add(
                SpeechRecognitionEvent(
                  transcript: _lastTranscript.trim(),
                  isFinal: true,
                  confidence: 0.85,
                ),
              );
            }
            if (!(_controller?.isClosed ?? true)) {
              _controller!.close();
            }
          });
        }
      },
      onError: (error) {
        _endDebounce?.cancel();
        if (_controller?.isClosed ?? true) return;
        if (_emittedFinal) return;
        if (_lastTranscript.trim().isNotEmpty) {
          _emittedFinal = true;
          _controller!.add(
            SpeechRecognitionEvent(
              transcript: _lastTranscript.trim(),
              isFinal: true,
              confidence: 0.8,
            ),
          );
          _controller!.close();
          return;
        }
        final msg = switch (error.errorMsg) {
          'not-allowed' || 'permission-denied' =>
            'Microphone permission denied. Allow mic in Chrome settings or type below.',
          'no-speech' || 'error_no_match' =>
            'No speech heard. Tap the mic and speak clearly, or type below.',
          'network' =>
            'Speech service network error. Check internet or type below.',
          _ =>
            'Speech error (${error.errorMsg}). Please try again or type below.',
        };
        _controller!.addError(msg);
        _controller!.close();
      },
    );
    return _initialized;
  }

  @override
  Future<SpeechAvailability> checkAvailability(VoiceLanguage language) async {
    try {
      final ready = await _ensureInitialized();
      if (!ready) {
        return const SpeechAvailability(
          isAvailable: false,
          supportedLocales: [],
          statusMessage:
              'Microphone / Speech recognition unavailable in this browser. Allow mic permission in Chrome or type below.',
        );
      }
      // Return immediately without awaiting slow locale enumeration so
      // browser SpeechRecognition starts on the same user gesture.
      return SpeechAvailability(
        isAvailable: true,
        supportedLocales: [language.localeId, 'en-IN', 'hi-IN', 'te-IN'],
      );
    } on MissingPluginException {
      return const SpeechAvailability(
        isAvailable: false,
        supportedLocales: [],
        statusMessage:
            'Speech plugin unavailable in this environment. Use manual transcript input below.',
      );
    } catch (e) {
      return SpeechAvailability(
        isAvailable: false,
        supportedLocales: const [],
        statusMessage:
            'Speech recognition unavailable ($e). Use manual transcript input below.',
      );
    }
  }

  @override
  Stream<SpeechRecognitionEvent> startListening({
    required VoiceLanguage language,
  }) {
    _endDebounce?.cancel();
    _sessionSeq += 1;
    final currentSeq = _sessionSeq;
    _controller?.close();
    _controller = StreamController<SpeechRecognitionEvent>.broadcast();
    _lastTranscript = '';
    _emittedFinal = false;

    Future<void>(() async {
      try {
        final ready = await _ensureInitialized();
        if (!ready) {
          if (!(_controller?.isClosed ?? true)) {
            _controller!.addError(
              'Microphone permission or browser speech recognition unavailable. Use text box below.',
            );
            await _controller!.close();
          }
          return;
        }
        await _speech.listen(
          listenOptions: stt.SpeechListenOptions(
            localeId: language.localeId,
            partialResults: true,
            cancelOnError: false,
            listenFor: const Duration(seconds: 30),
            pauseFor: const Duration(seconds: 5),
          ),
          onResult: (result) {
            if (currentSeq != _sessionSeq || (_controller?.isClosed ?? true)) {
              return;
            }
            _endDebounce?.cancel();
            if (result.recognizedWords.trim().isNotEmpty) {
              _lastTranscript = result.recognizedWords.trim();
            }
            if (result.finalResult) {
              _emittedFinal = true;
            }
            _controller!.add(
              SpeechRecognitionEvent(
                transcript: result.recognizedWords,
                isFinal: result.finalResult,
                confidence: result.confidence,
              ),
            );
            if (result.finalResult) {
              _controller!.close();
            }
          },
        );
      } catch (e) {
        if (!(_controller?.isClosed ?? true)) {
          _controller!.addError(e);
          await _controller!.close();
        }
      }
    });

    return _controller!.stream;
  }

  @override
  Future<void> stopListening() async {
    _endDebounce?.cancel();
    try {
      await _speech.stop();
    } catch (_) {}
    if (!(_controller?.isClosed ?? true)) {
      await _controller!.close();
    }
  }

  @override
  Future<void> cancelListening() async {
    _endDebounce?.cancel();
    _sessionSeq += 1;
    _lastTranscript = '';
    _emittedFinal = true;
    try {
      await _speech.cancel();
    } catch (_) {}
    await _controller?.close();
  }
}

/// Device TTS implementation backed by `flutter_tts` with graceful fallback.
class DeviceTextToSpeechService implements TextToSpeechService {
  final FlutterTts _tts = FlutterTts();

  @override
  Future<TtsAvailability> checkAvailability(VoiceLanguage language) async {
    try {
      try {
        await _tts.setLanguage(language.localeId);
      } on MissingPluginException {
        rethrow;
      } catch (_) {
        // Browser/device may lack the specific regional voice yet still speak via default/en-IN.
      }
      return const TtsAvailability(isReady: true, providerName: 'flutter_tts');
    } on MissingPluginException {
      return const TtsAvailability(
        isReady: false,
        providerName: 'flutter_tts',
        message: 'TTS unavailable in this environment.',
      );
    } catch (e) {
      return TtsAvailability(
        isReady: false,
        providerName: 'flutter_tts',
        message: 'TTS unavailable: $e',
      );
    }
  }

  @override
  Future<void> speak({
    required String text,
    required VoiceLanguage language,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(kIsWeb ? 0.95 : 0.48);
      try {
        await _tts.setLanguage(language.localeId);
      } catch (_) {
        try {
          await _tts.setLanguage('en-IN');
        } catch (_) {}
      }
      await _tts.speak(clean);
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

/// Connects voice intent extraction to live shop customers, products, and reports.
class ShopConnectedIntentService implements IntentUnderstandingService {
  ShopConnectedIntentService(this._ref)
    : _fallbackParser = Phase1PreviewIntentService();

  final Ref _ref;
  final Phase1PreviewIntentService _fallbackParser;

  @override
  bool get isCloudBackendConnected =>
      _ref.read(appConfigProvider).isGeminiBackendConfigured;

  @override
  Future<IntentParseResult> understand(IntentRequestContext context) async {
    final shopState = _ref.read(shopControllerProvider);
    ProposedTransaction? cloudProposal;
    if (isCloudBackendConnected && shopState.activeShop != null) {
      try {
        cloudProposal = await _ref
            .read(firebaseCloudServiceProvider)
            .callGeminiVoiceIntent(
              shopId: shopState.activeShop!.shopId,
              transcript: context.transcript,
              language: context.language,
              idempotencyKey: context.sessionId,
            );
      } catch (_) {
        // Cloud Function not deployed or user offline -> fall back safely.
      }
    }

    final base = cloudProposal != null
        ? IntentParseResult(
            proposedTransaction: cloudProposal,
            userFacingResponse: 'Parsed by Gemini Cloud Function.',
            isFromLocalPreview: false,
          )
        : await _fallbackParser.understand(context);
    var proposal = base.proposedTransaction.copyWith(
      isPreviewOnly: !shopState.isAuthenticated,
    );

    if (!shopState.isAuthenticated) {
      return base;
    }

    // Resolve real customer records from the authenticated shop.
    // Also match custom shop customers even if rule parser didn't have their name in its static list.
    if (proposal.customerName == null) {
      final lowerTx = context.transcript.toLowerCase();
      final dynamicMatches = shopState.shopCustomers.where((c) {
        final firstToken = c.name.trim().toLowerCase().split(' ').first;
        return firstToken.length >= 3 && lowerTx.contains(firstToken);
      }).toList();
      if (dynamicMatches.isNotEmpty) {
        final missing = List<String>.from(proposal.missingFields)
          ..remove('customer_name');
        proposal = proposal.copyWith(
          customerName: dynamicMatches.first.name.split(' ').first,
          missingFields: missing,
        );
      }
    }

    if (proposal.customerName != null) {
      final query = proposal.customerName!.trim().toLowerCase();
      final matches = shopState.shopCustomers
          .where((c) => c.name.toLowerCase().contains(query))
          .map(
            (c) => EntityCandidate(
              id: c.id,
              name: c.name,
              subtitle: 'Due: ${formatInrFromPaise(c.outstandingPaise)}',
              outstandingPaise: c.outstandingPaise,
            ),
          )
          .toList();

      if (matches.length == 1) {
        proposal = proposal.copyWith(
          customerId: matches.first.id,
          customerName: matches.first.name,
          candidateCustomers: matches,
        );
      } else if (matches.length > 1) {
        proposal = ProposedTransaction(
          idempotencyKey: proposal.idempotencyKey,
          intent: proposal.intent,
          language: proposal.language,
          transcript: proposal.transcript,
          customerName: proposal.customerName,
          items: proposal.items,
          amountPaise: proposal.amountPaise,
          missingFields: proposal.missingFields,
          candidateCustomers: matches,
          confidence: proposal.confidence,
          requiresConfirmation: proposal.requiresConfirmation,
          isPreviewOnly: false,
        );
      } else if (proposal.customerId != null &&
          proposal.customerId!.startsWith('preview-')) {
        proposal = ProposedTransaction(
          idempotencyKey: proposal.idempotencyKey,
          intent: proposal.intent,
          language: proposal.language,
          transcript: proposal.transcript,
          customerId: null,
          customerName: proposal.customerName,
          supplierName: proposal.supplierName,
          items: proposal.items,
          amountPaise: proposal.amountPaise,
          missingFields: proposal.missingFields,
          candidateCustomers: const [],
          confidence: proposal.confidence,
          requiresConfirmation: proposal.requiresConfirmation,
          isPreviewOnly: false,
        );
      }
    }

    final lang = context.language;
    String tr({required String en, required String hi, required String te}) {
      return switch (lang) {
        VoiceLanguage.telugu => te,
        VoiceLanguage.hindi => hi,
        VoiceLanguage.englishIndia => en,
      };
    }

    // Build clear before -> after preview summary so the AI explains what is updating before saving.
    final matchedProd = _findMatchingProduct(proposal, shopState);
    if (proposal.intent == VoiceIntent.updateProductPrice &&
        proposal.amountPaise != null &&
        proposal.amountPaise! > 0) {
      if (matchedProd != null) {
        final oldPrice = formatInrFromPaise(matchedProd.sellingPricePaise);
        final newPrice = formatInrFromPaise(proposal.amountPaise!);
        proposal = proposal.copyWith(
          actionSummary: tr(
            en: 'Update ${matchedProd.name} price: $oldPrice -> $newPrice / ${matchedProd.unit}. Confirm?',
            hi: '${matchedProd.name} का दाम $oldPrice से बदलकर $newPrice / ${matchedProd.unit} कर दूं?',
            te: '${matchedProd.name} ధర $oldPrice నుండి $newPrice / ${matchedProd.unit} కి మార్చమంటారా?',
          ),
        );
      } else {
        final newPrice = formatInrFromPaise(proposal.amountPaise!);
        final itemLabel = proposal.items.isNotEmpty
            ? proposal.items.first.name
            : 'New Product';
        proposal = proposal.copyWith(
          actionSummary: tr(
            en: 'Add new product "$itemLabel" at $newPrice? Confirm?',
            hi: 'नया सामान "$itemLabel" $newPrice में जोड़ दूं?',
            te: 'కొత్త వస్తువు "$itemLabel" ధర $newPrice గా జోడించమంటారా?',
          ),
        );
      }
    } else if (proposal.intent == VoiceIntent.updateProductStock &&
        proposal.items.isNotEmpty &&
        (proposal.items.first.quantity ?? 0) > 0) {
      final qty = proposal.items.first.quantity!;
      final isReduce = _isStockReduction(context.transcript);
      final qtyStr = qty == qty.roundToDouble()
          ? qty.toInt().toString()
          : qty.toString();
      if (matchedProd != null) {
        final nextStock = (matchedProd.currentStock + (isReduce ? -qty : qty))
            .clamp(0.0, 1e9);
        proposal = proposal.copyWith(
          actionSummary: tr(
            en: '${isReduce ? 'Reduce' : 'Add'} ${matchedProd.name} stock: ${matchedProd.currentStock} ${isReduce ? '-' : '+'} $qtyStr = $nextStock ${matchedProd.unit}. Confirm?',
            hi: '${matchedProd.name} स्टॉक ${isReduce ? 'कम करें' : 'बढ़ाएं'}: ${matchedProd.currentStock} ${isReduce ? '-' : '+'} $qtyStr = $nextStock ${matchedProd.unit}. सेव कर दूं?',
            te: '${matchedProd.name} స్టాక్ ${isReduce ? 'తగ్గించండి' : 'పెంచండి'}: ${matchedProd.currentStock} ${isReduce ? '-' : '+'} $qtyStr = $nextStock ${matchedProd.unit}. సేవ్ చేయమంటారా?',
          ),
        );
      } else {
        final itemLabel = proposal.items.first.name;
        proposal = proposal.copyWith(
          actionSummary: tr(
            en: 'Add "$itemLabel" with opening stock $qtyStr into Inventory?',
            hi: '"$itemLabel" ($qtyStr स्टॉक) इन्वेंटरी में जोड़ दूं?',
            te: '"$itemLabel" ($qtyStr స్టాక్) ఇన్వెంటరీలో జోడించమంటారా?',
          ),
        );
      }
    } else if (proposal.intent == VoiceIntent.recordCreditSale &&
        proposal.amountPaise != null) {
      final cust = proposal.customerName ?? 'Customer';
      proposal = proposal.copyWith(
        actionSummary: tr(
          en: 'Add ${proposal.formattedAmount} Khata Udhaar to $cust. Confirm?',
          hi: '$cust के खाते में ${proposal.formattedAmount} उधार लिख दूं?',
          te: '$cust ఖాతాలో ${proposal.formattedAmount} ఉధార్ నమోదు చేయమంటారా?',
        ),
      );
    } else if (proposal.intent == VoiceIntent.recordPaymentReceived &&
        proposal.amountPaise != null) {
      final cust = proposal.customerName ?? 'Customer';
      proposal = proposal.copyWith(
        actionSummary: tr(
          en: 'Receive ${proposal.formattedAmount} payment from $cust and reduce their Udhaar. Confirm?',
          hi: '$cust से ${proposal.formattedAmount} जमा करके उधार कम कर दूं?',
          te: '$cust నుండి ${proposal.formattedAmount} జమ చేసి బాకీ తగ్గించమంటారా?',
        ),
      );
    }

    // Answer live shop queries strictly from stored records (never invented).
    String response = base.userFacingResponse;
    if (!proposal.intent.isFinancialMutation &&
        proposal.intent != VoiceIntent.unknown) {
      switch (proposal.intent) {
        case VoiceIntent.checkTodaySales:
          final total = formatInrFromPaise(shopState.todayTotalSalesPaise);
          final bills = shopState.todaySales.length;
          final cash = formatInrFromPaise(shopState.todayCashPaise);
          final upi = formatInrFromPaise(shopState.todayUpiPaise);
          final asksBalanceToo =
              context.transcript.toLowerCase().contains('balance') ||
              context.transcript.toLowerCase().contains('udhaar') ||
              context.transcript.toLowerCase().contains('baaki') ||
              context.transcript.contains('బాకీ') ||
              context.transcript.contains('बकाया');
          final due = formatInrFromPaise(shopState.totalCustomerUdhaarPaise);
          response = asksBalanceToo
              ? tr(
                  en: "Today's sales: $total across $bills bill(s) (Cash: $cash, UPI: $upi). Total customer Udhaar balance due: $due.",
                  hi: 'आज की कुल बिक्री: $total ($bills बिल — नकद: $cash, UPI: $upi)। कुल ग्राहक बकाया: $due।',
                  te: 'నేటి మొత్తం అమ్మకాలు: $total ($bills బిల్లులు — నగదు: $cash, UPI: $upi). కస్టమర్ల మొత్తం బాకీ: $due.',
                )
              : tr(
                  en: "Today's sales: $total across $bills bill(s) (Cash: $cash, UPI: $upi).",
                  hi: 'आज की कुल बिक्री: $total ($bills बिल — नकद: $cash, UPI: $upi)।',
                  te: 'నేటి మొత్తం అమ్మకాలు: $total ($bills బిల్లులు — నగదు: $cash, UPI: $upi).',
                );
        case VoiceIntent.checkCustomerBalance:
          if (proposal.customerId != null) {
            final cust = shopState.shopCustomers
                .where((c) => c.id == proposal.customerId)
                .firstOrNull;
            if (cust != null) {
              final bal = formatInrFromPaise(cust.outstandingPaise);
              response = tr(
                en: '${cust.name} has an outstanding Udhaar balance of $bal.',
                hi: '${cust.name} का कुल उधार बकाया $bal है।',
                te: '${cust.name} కి మొత్తం బాకీ $bal ఉంది.',
              );
            }
          } else {
            final totalDue = formatInrFromPaise(
              shopState.totalCustomerUdhaarPaise,
            );
            final count = shopState.shopCustomers.length;
            response = tr(
              en: 'Total market Udhaar across $count customers is $totalDue.',
              hi: '$count ग्राहकों पर कुल बाज़ार उधार $totalDue है।',
              te: '$count మంది కస్టమర్ల వద్ద మొత్తం బాకీ $totalDue.',
            );
          }
        case VoiceIntent.checkSupplierBalance:
          final payable = formatInrFromPaise(
            shopState.totalSupplierPayablesPaise,
          );
          final supCount = shopState.shopSuppliers.length;
          response = tr(
            en: 'Total supplier payables across $supCount suppliers: $payable.',
            hi: '$supCount सप्लायरों का कुल देना बाकी: $payable।',
            te: '$supCount మంది సప్లయర్లకు చెల్లించాల్సిన బాకీ: $payable.',
          );
        case VoiceIntent.checkLowStock:
        case VoiceIntent.checkStock:
          final low = shopState.lowStockProducts;
          final itemsList = low
              .map((p) => '${p.name} (${p.currentStock} ${p.unit})')
              .join(', ');
          response = low.isEmpty
              ? tr(
                  en: 'All ${shopState.shopProducts.length} products have healthy stock levels.',
                  hi: 'सभी ${shopState.shopProducts.length} सामान का स्टॉक पर्याप्त है।',
                  te: 'మొత్తం ${shopState.shopProducts.length} వస్తువుల స్టాక్ సరిపడా ఉంది.',
                )
              : tr(
                  en: '${low.length} item(s) low on stock: $itemsList.',
                  hi: '${low.length} सामान का स्टॉक कम है: $itemsList।',
                  te: '${low.length} వస్తువుల స్టాక్ తక్కువగా ఉంది: $itemsList.',
                );
        case VoiceIntent.checkExpenses:
          final exp = formatInrFromPaise(shopState.totalExpensesPaise);
          response = tr(
            en: 'Total recorded expenses: $exp.',
            hi: 'कुल दर्ज खर्च: $exp।',
            te: 'నమోదైన మొత్తం ఖర్చులు: $exp.',
          );
        case VoiceIntent.checkProfit:
          final gross = formatInrFromPaise(shopState.grossProfitPaise);
          final op = formatInrFromPaise(
            shopState.estimatedOperatingProfitPaise,
          );
          response = tr(
            en: 'Estimated gross profit: $gross, estimated operating profit: $op.',
            hi: 'अनुमानित सकल लाभ: $gross, शुद्ध परिचालन लाभ: $op।',
            te: 'అంచనా గ్రాస్ లాభం: $gross, ఆపరేటింగ్ లాభం: $op.',
          );
        case VoiceIntent.showTransactionHistory:
          final recent = shopState.shopSales
              .take(3)
              .map(
                (s) =>
                    '${s.invoiceNumber}: ${formatInrFromPaise(s.totalPaise)}',
              )
              .join(', ');
          response = recent.isEmpty
              ? tr(
                  en: 'No sales transactions recorded yet.',
                  hi: 'अभी तक कोई बिक्री दर्ज नहीं हुई है।',
                  te: 'ఇప్పటివరకు అమ్మకాల వివరాలు నమోదు కాలేదు.',
                )
              : tr(
                  en: 'Recent bills: $recent.',
                  hi: 'ताज़ा बिल: $recent।',
                  te: 'తాజా బిల్లులు: $recent.',
                );
        default:
          break;
      }
    }

    return IntentParseResult(
      proposedTransaction: proposal,
      userFacingResponse: response,
      isFromLocalPreview: !isCloudBackendConnected,
    );
  }
}

/// Persists confirmed voice transactions into the real shop database/ledger.
class ShopConnectedFinancialRepository
    implements FinancialTransactionRepository {
  ShopConnectedFinancialRepository(this._ref)
    : _fallback = Phase1PreviewFinancialRepository();

  final Ref _ref;
  final Phase1PreviewFinancialRepository _fallback;

  @override
  bool get isCloudPersistenceReady =>
      _ref.read(appConfigProvider).isFirebaseConfigured;

  @override
  Future<TransactionCommitReceipt> commitConfirmedTransaction(
    ProposedTransaction transaction,
  ) async {
    final shopState = _ref.read(shopControllerProvider);
    if (!shopState.isAuthenticated) {
      return _fallback.commitConfirmedTransaction(transaction);
    }

    final controller = _ref.read(shopControllerProvider.notifier);
    final amountPaise = transaction.amountPaise ?? 0;

    switch (transaction.intent) {
      case VoiceIntent.recordCreditSale:
        final lineItems = _buildLineItems(transaction, shopState, amountPaise);
        final sale = await controller.createSale(
          items: lineItems,
          paymentMethod: PaymentMethod.credit,
          cashPaise: 0,
          upiPaise: 0,
          creditPaise: amountPaise,
          customerId: transaction.customerId,
          customerName: transaction.customerName,
          source: 'VOICE',
          idempotencyKey: transaction.idempotencyKey,
          allowInsufficientStockOverride: true,
        );
        return TransactionCommitReceipt(
          transactionId: sale.invoiceNumber,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: sale.createdAt,
          isCloudPersisted: isCloudPersistenceReady,
          message:
              'Saved credit sale ${sale.invoiceNumber} for ${sale.customerName} (${formatInrFromPaise(sale.totalPaise)}).',
        );

      case VoiceIntent.recordSale:
        final lineItems = _buildLineItems(transaction, shopState, amountPaise);
        final sale = await controller.createSale(
          items: lineItems,
          paymentMethod: PaymentMethod.cash,
          cashPaise: amountPaise,
          upiPaise: 0,
          creditPaise: 0,
          source: 'VOICE',
          idempotencyKey: transaction.idempotencyKey,
          allowInsufficientStockOverride: true,
        );
        return TransactionCommitReceipt(
          transactionId: sale.invoiceNumber,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: sale.createdAt,
          isCloudPersisted: isCloudPersistenceReady,
          message:
              'Saved cash sale ${sale.invoiceNumber} (${formatInrFromPaise(sale.totalPaise)}).',
        );

      case VoiceIntent.recordPaymentReceived:
        var targetCustomerId = transaction.customerId;
        var targetCustomerName = transaction.customerName;
        if (targetCustomerId == null ||
            targetCustomerId.startsWith('preview-')) {
          final query = (targetCustomerName ?? '').trim().toLowerCase();
          final matched = shopState.shopCustomers
              .where((c) => query.isNotEmpty && c.name.toLowerCase() == query)
              .firstOrNull;
          if (matched == null) {
            throw StateError(
              'Select an existing Khata customer before recording payment.',
            );
          }
          targetCustomerId = matched.id;
          targetCustomerName = matched.name;
        }
        final entry = await controller.receiveCustomerPayment(
          customerId: targetCustomerId,
          amountPaise: amountPaise,
          method: PaymentMethod.cash,
          note: 'Voice payment: "${transaction.transcript}"',
          idempotencyKey: transaction.idempotencyKey,
        );
        return TransactionCommitReceipt(
          transactionId: entry.reference,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: entry.createdAt,
          isCloudPersisted: isCloudPersistenceReady,
          message:
              'Recorded ${formatInrFromPaise(amountPaise)} payment from ${targetCustomerName ?? 'Customer'}. New due: ${formatInrFromPaise(entry.runningBalancePaise)}.',
        );

      case VoiceIntent.recordExpense:
        final expense = await controller.recordExpense(
          category: 'Shop Expense',
          amountPaise: amountPaise,
          paymentMethod: PaymentMethod.cash,
          description: transaction.transcript,
          idempotencyKey: transaction.idempotencyKey,
        );
        return TransactionCommitReceipt(
          transactionId: expense.id,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: expense.createdAt,
          isCloudPersisted: isCloudPersistenceReady,
          message: 'Saved expense ${formatInrFromPaise(amountPaise)}.',
        );

      case VoiceIntent.recordPurchase:
        for (final item in transaction.items) {
          final matchedProd = shopState.shopProducts
              .where(
                (p) => p.name.toLowerCase().contains(item.name.toLowerCase()),
              )
              .firstOrNull;
          if (matchedProd != null && (item.quantity ?? 0) > 0) {
            await controller.adjustProductStock(
              productId: matchedProd.id,
              deltaQty: item.quantity!,
              reason: 'PURCHASE_INWARD',
            );
          }
        }
        final purchaseExpense = await controller.recordExpense(
          category: 'Stock Purchase',
          amountPaise: amountPaise,
          paymentMethod: PaymentMethod.cash,
          description: transaction.transcript,
          idempotencyKey: transaction.idempotencyKey,
        );
        return TransactionCommitReceipt(
          transactionId: purchaseExpense.id,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: purchaseExpense.createdAt,
          isCloudPersisted: isCloudPersistenceReady,
          message:
              'Recorded stock purchase of ${formatInrFromPaise(amountPaise)}.',
        );

      case VoiceIntent.recordSupplierPayment:
        final supQuery =
            (transaction.supplierName ?? transaction.customerName ?? '')
                .trim()
                .toLowerCase();
        final matchedSup = shopState.shopSuppliers
            .where(
              (s) =>
                  supQuery.isNotEmpty &&
                  s.name.toLowerCase().contains(supQuery),
            )
            .firstOrNull;
        if (matchedSup != null) {
          await controller.paySupplier(
            supplierId: matchedSup.id,
            amountPaise: amountPaise,
          );
          return TransactionCommitReceipt(
            transactionId: 'sup-pay-${matchedSup.id}',
            idempotencyKey: transaction.idempotencyKey,
            committedAt: DateTime.now(),
            isCloudPersisted: isCloudPersistenceReady,
            message:
                'Recorded ${formatInrFromPaise(amountPaise)} payment to ${matchedSup.name}.',
          );
        }
        final supExp = await controller.recordExpense(
          category: 'Supplier Payment',
          amountPaise: amountPaise,
          paymentMethod: PaymentMethod.cash,
          description: transaction.transcript,
          idempotencyKey: transaction.idempotencyKey,
        );
        return TransactionCommitReceipt(
          transactionId: supExp.id,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: supExp.createdAt,
          isCloudPersisted: isCloudPersistenceReady,
          message: 'Saved supplier payment ${formatInrFromPaise(amountPaise)}.',
        );

      case VoiceIntent.updateProductPrice:
        final prod = _findMatchingProduct(transaction, shopState);
        if (prod != null) {
          final oldPrice = prod.sellingPricePaise;
          final updated = await controller.updateProductPrice(
            productId: prod.id,
            newSellingPricePaise: amountPaise,
          );
          return TransactionCommitReceipt(
            transactionId: updated.id,
            idempotencyKey: transaction.idempotencyKey,
            committedAt: DateTime.now(),
            isCloudPersisted: isCloudPersistenceReady,
            message:
                'Updated ${updated.name} price from ${formatInrFromPaise(oldPrice)} to ${formatInrFromPaise(amountPaise)}/${updated.unit}.',
          );
        }
        final itemName = transaction.items.isNotEmpty
            ? transaction.items.first.name
            : 'Voice Item';
        final createdProd = await controller.addProduct(
          name: itemName,
          sku: itemName.trim().toUpperCase().substring(
            0,
            itemName.trim().length.clamp(1, 6),
          ),
          category: 'Voice Added',
          unit: transaction.items.isNotEmpty
              ? (transaction.items.first.unit ?? 'pcs')
              : 'pcs',
          purchaseCostPaise: amountPaise,
          sellingPricePaise: amountPaise,
          currentStock: 10,
          minStock: 3,
        );
        return TransactionCommitReceipt(
          transactionId: createdProd.id,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: DateTime.now(),
          isCloudPersisted: isCloudPersistenceReady,
          message:
              'Added ${createdProd.name} at ${formatInrFromPaise(amountPaise)}/${createdProd.unit}.',
        );

      case VoiceIntent.updateProductStock:
        final qty = transaction.items.isNotEmpty
            ? (transaction.items.first.quantity ?? 1)
            : 1.0;
        final isReduce = _isStockReduction(transaction.transcript);
        final prod = _findMatchingProduct(transaction, shopState);
        if (prod != null) {
          await controller.adjustProductStock(
            productId: prod.id,
            deltaQty: isReduce ? -qty : qty,
            reason: isReduce ? 'VOICE_STOCK_REDUCE' : 'VOICE_STOCK_INWARD',
          );
          final nextStock = (prod.currentStock + (isReduce ? -qty : qty)).clamp(
            0.0,
            1e9,
          );
          return TransactionCommitReceipt(
            transactionId: 'stk-${prod.id}',
            idempotencyKey: transaction.idempotencyKey,
            committedAt: DateTime.now(),
            isCloudPersisted: isCloudPersistenceReady,
            message:
                'Updated ${prod.name} stock from ${prod.currentStock} to $nextStock ${prod.unit}.',
          );
        }
        final newName = transaction.items.isNotEmpty
            ? transaction.items.first.name
            : 'Voice Item';
        final addedProd = await controller.addProduct(
          name: newName,
          sku: newName.trim().toUpperCase().substring(
            0,
            newName.trim().length.clamp(1, 6),
          ),
          category: 'Voice Added',
          unit: transaction.items.isNotEmpty
              ? (transaction.items.first.unit ?? 'pcs')
              : 'pcs',
          purchaseCostPaise: 0,
          sellingPricePaise: amountPaise > 0 ? amountPaise : 5000,
          currentStock: qty,
          minStock: 3,
        );
        return TransactionCommitReceipt(
          transactionId: addedProd.id,
          idempotencyKey: transaction.idempotencyKey,
          committedAt: DateTime.now(),
          isCloudPersisted: isCloudPersistenceReady,
          message:
              'Added ${addedProd.name} with stock ${addedProd.currentStock} ${addedProd.unit}.',
        );

      default:
        return _fallback.commitConfirmedTransaction(transaction);
    }
  }

  List<SaleLineItem> _buildLineItems(
    ProposedTransaction tx,
    ShopState shopState,
    int totalPaise,
  ) {
    if (tx.items.isEmpty) {
      return [
        SaleLineItem(
          productName: 'Voice Sale Item',
          quantity: 1,
          unit: 'pcs',
          unitPricePaise: totalPaise,
          costPricePaise: totalPaise,
        ),
      ];
    }

    final result = <SaleLineItem>[];
    final count = tx.items.length;
    var allocated = 0;

    for (var i = 0; i < count; i++) {
      final item = tx.items[i];
      final matchedProd = shopState.shopProducts
          .where((p) => p.name.toLowerCase().contains(item.name.toLowerCase()))
          .firstOrNull;
      final rawQty = (item.quantity != null && item.quantity! > 0)
          ? item.quantity!
          : 1.0;
      final itemShare = i == count - 1
          ? (totalPaise - allocated)
          : (totalPaise ~/ count);
      allocated += itemShare;
      final unitPrice = (itemShare / rawQty).round();
      final exactMatch =
          unitPrice > 0 && (unitPrice * rawQty).round() == itemShare;
      final qtyLabel = rawQty == rawQty.roundToDouble()
          ? rawQty.toInt().toString()
          : rawQty.toString();
      final unitBase = matchedProd?.unit ?? item.unit ?? 'pcs';

      result.add(
        SaleLineItem(
          productId: matchedProd?.id,
          productName: matchedProd?.name ?? item.name,
          quantity: exactMatch ? rawQty : 1,
          unit: exactMatch ? unitBase : '$qtyLabel $unitBase',
          unitPricePaise: exactMatch ? unitPrice : itemShare,
          costPricePaise:
              matchedProd?.purchaseCostPaise ??
              (exactMatch ? unitPrice : itemShare),
        ),
      );
    }
    return result;
  }
}

Product? _findMatchingProduct(ProposedTransaction tx, ShopState shopState) {
  final queryTerms = <String>[
    ...tx.items.map((e) => e.name.toLowerCase()),
    ...tx.transcript.toLowerCase().split(RegExp(r'\s+')),
  ].where((t) => t.length >= 2).toList();

  for (final prod in shopState.shopProducts) {
    final prodName = prod.name.toLowerCase();
    for (final term in queryTerms) {
      if (prodName.contains(term)) {
        return prod;
      }
    }
  }
  return null;
}

bool _isStockReduction(String transcript) {
  final lower = transcript.toLowerCase();
  return lower.contains('reduce') ||
      lower.contains('remove') ||
      lower.contains('minus') ||
      lower.contains('kam') ||
      lower.contains('damage') ||
      transcript.contains('తగ్గించు') ||
      transcript.contains('कम');
}
