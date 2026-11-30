import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vyapar_voice/features/voice/application/conversation_manager.dart';
import 'package:vyapar_voice/features/voice/data/services/phase1_services.dart';
import 'package:vyapar_voice/features/voice/domain/models/voice_intent.dart';
import 'package:vyapar_voice/features/voice/domain/models/voice_language.dart';
import 'package:vyapar_voice/features/voice/domain/models/voice_status.dart';

void main() {
  group('formatInrFromPaise', () {
    test('formats whole rupees and paise cleanly in Indian grouping', () {
      expect(formatInrFromPaise(12000), '₹120');
      expect(formatInrFromPaise(12050), '₹120.50');
      expect(formatInrFromPaise(10000000), '₹1,00,000');
      expect(formatInrFromPaise(505), '₹5.05');
    });
  });

  group('ConversationManager state machine', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('starts idle in Hindi and switches languages cleanly', () async {
      final manager = container.read(conversationManagerProvider.notifier);
      expect(
        container.read(conversationManagerProvider).status,
        VoiceStatus.idle,
      );
      expect(
        container.read(conversationManagerProvider).language,
        VoiceLanguage.hindi,
      );

      await manager.setLanguage(VoiceLanguage.telugu);
      expect(
        container.read(conversationManagerProvider).language,
        VoiceLanguage.telugu,
      );

      await manager.setLanguage(VoiceLanguage.englishIndia);
      expect(
        container.read(conversationManagerProvider).language,
        VoiceLanguage.englishIndia,
      );
    });

    test(
      'asks disambiguation for duplicate Ramesh then confirms and saves preview',
      () async {
        final manager = container.read(conversationManagerProvider.notifier);

        await manager.submitTranscript(
          'Ramesh ki 2 kilo rice 120 rupees udhaar diya',
        );

        var state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.clarification);
        expect(state.pendingTransaction, isNotNull);
        expect(state.pendingTransaction!.candidateCustomers.length, 2);

        // Select specific Ramesh customer.
        await manager.selectCustomerCandidate(
          state.pendingTransaction!.candidateCustomers.first,
        );

        state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.confirmation);
        expect(state.pendingTransaction!.amountPaise, 12000);
        expect(state.pendingTransaction!.customerName, 'Ramesh (Kirana Lane)');

        // Unrelated sentence should NOT auto-confirm or discard pending entry.
        await manager.submitTranscript('hello what is today weather');
        state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.confirmation);
        expect(state.pendingTransaction, isNotNull);

        // Explicit confirmation completes preview draft.
        await manager.confirmPendingTransaction();

        state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.success);
        expect(state.pendingTransaction, isNull);
      },
    );

    test(
      'asks for missing amount and completes after clarification answer',
      () async {
        final manager = container.read(conversationManagerProvider.notifier);

        await manager.submitTranscript('Suresh ko rice udhaar diya');
        var state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.clarification);
        expect(
          state.pendingTransaction!.missingFields,
          contains('amount_paise'),
        );

        await manager.submitTranscript('150 rupees');
        state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.confirmation);
        expect(state.pendingTransaction!.amountPaise, 15000);
      },
    );

    test('cancellation discards pending transaction without saving', () async {
      final manager = container.read(conversationManagerProvider.notifier);

      await manager.submitTranscript('Suresh ne 50 rupees diye');
      expect(
        container.read(conversationManagerProvider).status,
        VoiceStatus.confirmation,
      );

      await manager.cancelPendingTransaction();
      final state = container.read(conversationManagerProvider);
      expect(state.status, VoiceStatus.idle);
      expect(state.pendingTransaction, isNull);
    });

    test(
      'offline status blocks commit and never shows false success',
      () async {
        final manager = container.read(conversationManagerProvider.notifier);

        await manager.submitTranscript('Suresh ne 50 rupees diye');
        expect(
          container.read(conversationManagerProvider).status,
          VoiceStatus.confirmation,
        );

        manager.setOnlineStatus(false);
        await manager.confirmPendingTransaction();

        final state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.offline);
        expect(state.pendingTransaction, isNotNull);
      },
    );

    test('idempotency key prevents duplicate preview commits', () async {
      final repo = Phase1PreviewFinancialRepository();
      const proposal = ProposedTransaction(
        idempotencyKey: 'idem-key-12345678',
        intent: VoiceIntent.recordCreditSale,
        language: VoiceLanguage.englishIndia,
        transcript: 'Suresh 120 rupees udhaar',
        customerId: 'cust-suresh-1',
        customerName: 'Suresh',
        amountPaise: 12000,
      );

      final first = await repo.commitConfirmedTransaction(proposal);
      final second = await repo.commitConfirmedTransaction(proposal);

      expect(first.transactionId, second.transactionId);
      expect(first.isCloudPersisted, isFalse);
    });

    test(
      'parses multi-item flagship sentence and sums ₹500 + ₹300 to ₹800',
      () async {
        final manager = container.read(conversationManagerProvider.notifier);

        await manager.submitTranscript(
          'Today I sold 5 kg rice for ₹500 and 2 litres oil for ₹300',
        );

        final state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.confirmation);
        expect(state.pendingTransaction, isNotNull);
        expect(state.pendingTransaction!.items.length, 2);
        expect(state.pendingTransaction!.amountPaise, 80000);
        expect(state.pendingTransaction!.formattedAmount, '₹800');
      },
    );

    test(
      'recognizes Telugu & Hindi dashboard voice queries instead of unknown',
      () async {
        final manager = container.read(conversationManagerProvider.notifier);

        await manager.setLanguage(VoiceLanguage.telugu);
        await manager.submitTranscript('నేటి మొత్తం అమ్మకాలు చెప్పు');
        var state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.success);

        await manager.submitTranscript('తక్కువ స్టాక్ ఉన్న వస్తువులు ఏవి?');
        state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.success);

        await manager.setLanguage(VoiceLanguage.hindi);
        await manager.submitTranscript('आज की कुल बिक्री बताओ');
        state = container.read(conversationManagerProvider);
        expect(state.status, VoiceStatus.success);
      },
    );
  });
}
