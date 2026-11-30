import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../pos/presentation/bill_receipt_and_customizer.dart';
import '../../voice/application/conversation_manager.dart';
import '../../voice/domain/models/voice_intent.dart';
import '../../voice/domain/models/voice_language.dart';

/// Opens the UPI Soundbox & Payment Apps Connector modal sheet.
Future<void> showUpiSoundboxSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: VyaparColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _UpiSoundboxSheet(),
  );
}

class _UpiSoundboxSheet extends ConsumerStatefulWidget {
  const _UpiSoundboxSheet();

  @override
  ConsumerState<_UpiSoundboxSheet> createState() => _UpiSoundboxSheetState();
}

class _UpiSoundboxSheetState extends ConsumerState<_UpiSoundboxSheet> {
  final _senderCtrl = TextEditingController(text: 'Krishna');
  final _amountCtrl = TextEditingController(text: '1000');
  String _selectedApp = 'PhonePe';
  String? _statusBanner;

  static const _apps = ['PhonePe', 'Paytm', 'GPay', 'FamPay'];

  @override
  void dispose() {
    _senderCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _triggerIncomingPaymentAlert() async {
    final sender = _senderCtrl.text.trim().isEmpty
        ? 'Customer'
        : _senderCtrl.text.trim();
    final rupees = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (rupees <= 0) {
      setState(() => _statusBanner = 'Enter a valid amount > ₹0.');
      return;
    }

    final amountPaise = (rupees * 100).round();
    final lang = VoiceLanguage.fromLocale(
      ref.read(shopControllerProvider).db.preferredLanguageLocale,
    );

    try {
      await ref
          .read(shopControllerProvider.notifier)
          .recordIncomingUpiPayment(
            senderName: sender,
            amountPaise: amountPaise,
            providerApp: _selectedApp,
          );
      final formatted = formatInrFromPaise(amountPaise);
      final announcement = switch (lang) {
        VoiceLanguage.telugu =>
          '$sender నుండి $formatted మీ దుకాణ ఖాతాకు ($_selectedApp) జమ అయ్యాయి.',
        VoiceLanguage.hindi =>
          '$sender से आपके दुकान खाते में $formatted ($_selectedApp) प्राप्त हुए हैं।',
        VoiceLanguage.englishIndia =>
          'Received $formatted from $sender via $_selectedApp in your shop account.',
      };

      setState(() => _statusBanner = announcement);
      await ref
          .read(conversationManagerProvider.notifier)
          .speakAnnouncement(announcement);
    } catch (e) {
      setState(() => _statusBanner = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final shop = state.activeShop;
    final upiId = shop?.settlementUpiId ?? 'shop@upi';
    final shopName = Uri.encodeComponent(shop?.name ?? 'VyaparVoice Shop');
    final upiLink = 'upi://pay?pa=$upiId&pn=$shopName&cu=INR';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VyaparColors.borderLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: VyaparColors.lightAqua,
                    child: Icon(
                      Icons.campaign_rounded,
                      color: VyaparColors.deepTeal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      strings.tr(
                        en: 'UPI Soundbox & Payment Apps',
                        hi: 'UPI साउंडबॉक्स व पेमेंट ऐप्स',
                        te: 'UPI సౌండ్‌బాక్స్ & పేమెంట్ యాప్స్',
                      ),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VyaparColors.softMintLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: VyaparColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shop UPI ID: $upiId',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        VyaparUpiQrCode(
                          upiId: upiId,
                          payeeName: shop?.name ?? 'VyaparVoice Shop',
                          amountPaise:
                              ((double.tryParse(_amountCtrl.text.trim()) ?? 0) *
                                      100)
                                  .round(),
                          size: 92,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Scan with PhonePe, Paytm, GPay, or FamPay:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: VyaparColors.slateMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: upiLink),
                                  );
                                  if (context.mounted) {
                                    setState(
                                      () => _statusBanner =
                                          'Copied UPI link: $upiLink',
                                    );
                                  }
                                },
                                icon: const Icon(Icons.copy_rounded, size: 17),
                                label: const Text('Copy upi://pay Link'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'AI Payment Voice Announcer (Soundbox Demo)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _apps.map((app) {
                  return ChoiceChip(
                    label: Text(app),
                    selected: _selectedApp == app,
                    onSelected: (_) => setState(() => _selectedApp = app),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _senderCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Sender Name',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const ValueKey('trigger_upi_soundbox_btn'),
                  onPressed: _triggerIncomingPaymentAlert,
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text('Receive & Announce Payment Aloud'),
                ),
              ),
              if (_statusBanner != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: VyaparColors.successSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _statusBanner!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: VyaparColors.deepTeal,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VyaparColors.warningSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How Live PhonePe / Paytm / FamPay Connection Works',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '• Consumer apps (personal FamPay/PhonePe) do not expose APIs to read bank transfers directly.\n'
                      '• For automatic "Received ₹1,000 from Krishna" voice alerts in production, connect a Merchant account (PhonePe Business, Paytm for Business, Razorpay, or Cashfree) webhook to our Firebase Cloud Function (`upiPaymentWebhook`).\n'
                      '• Use the button above right now to record & hear live AI Soundbox announcements in Telugu, Hindi, or English.',
                      style: TextStyle(
                        fontSize: 12,
                        color: VyaparColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
