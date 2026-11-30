/// Represents setup readiness for a single external integration or phase.
class IntegrationStatusItem {
  const IntegrationStatusItem({
    required this.name,
    required this.phaseLabel,
    required this.isConfigured,
    required this.summary,
  });

  final String name;
  final String phaseLabel;
  final bool isConfigured;
  final String summary;
}

/// Central configuration and honest readiness reporting.
class AppConfig {
  const AppConfig({
    this.isFirebaseConfigured = false,
    this.isEmulatorMode = false,
    this.isDeviceSttConfigured = true,
    this.isCloudSttConfigured = false,
    this.isGeminiBackendConfigured = false,
    this.isTtsConfigured = true,
    this.isAndroidSdkReady = false,
    this.firebaseStatusMessage =
        'Firebase not configured yet — persistent local store active.',
  });

  final bool isFirebaseConfigured;
  final bool isEmulatorMode;
  final bool isDeviceSttConfigured;
  final bool isCloudSttConfigured;
  final bool isGeminiBackendConfigured;
  final bool isTtsConfigured;
  final bool isAndroidSdkReady;
  final String firebaseStatusMessage;

  bool get isPreviewModeOnly => !isFirebaseConfigured;

  List<IntegrationStatusItem> get integrationChecklist => [
    const IntegrationStatusItem(
      name: 'Local Persistent Shop Store & RBAC',
      phaseLabel: 'Free • Active',
      isConfigured: true,
      summary:
          'Persistent storage via SharedPreferences, integer-paise ledger, stock movements, and 5-role RBAC.',
    ),
    const IntegrationStatusItem(
      name: 'Multilingual Voice AI Engine (TE / HI / EN)',
      phaseLabel: 'Free • Built-In',
      isConfigured: true,
      summary:
          'Handles Cash/Udhaar sales, payments, expenses, price & stock updates, and live queries with zero API keys.',
    ),
    IntegrationStatusItem(
      name: 'Device Speech-to-Text (speech_to_text)',
      phaseLabel: 'Free • On-Device',
      isConfigured: isDeviceSttConfigured,
      summary: isDeviceSttConfigured
          ? 'Browser/device mic recognition active with editable transcript fallback.'
          : 'Device STT unavailable on this platform; manual fallback active.',
    ),
    IntegrationStatusItem(
      name: 'AI Voice & UPI Soundbox (flutter_tts)',
      phaseLabel: 'Free • On-Device',
      isConfigured: isTtsConfigured,
      summary: isTtsConfigured
          ? 'Automatic spoken confirmations & UPI Soundbox alerts in Telugu, Hindi, and English.'
          : 'TTS unavailable on this device.',
    ),
    const IntegrationStatusItem(
      name: 'UPI Apps Connector (PhonePe / Paytm / GPay / FamPay)',
      phaseLabel: 'Free • NPCI UPI',
      isConfigured: true,
      summary:
          'Generate upi://pay deep links for any UPI app and announce incoming payments via AI Soundbox.',
    ),
    IntegrationStatusItem(
      name: 'Firebase Spark Auth, Firestore & Hosting',
      phaseLabel: 'Free • Spark',
      isConfigured: isFirebaseConfigured,
      summary: firebaseStatusMessage,
    ),
    IntegrationStatusItem(
      name: 'Optional Paid Upgrades (Blaze Cloud Functions / Gemini API)',
      phaseLabel: 'Optional Paid',
      isConfigured: isGeminiBackendConfigured,
      summary: isGeminiBackendConfigured
          ? 'Gemini Cloud Functions & automated payment webhooks active.'
          : 'Not needed on Free Spark plan — built-in Voice AI & Soundbox already run completely free.',
    ),
  ];
}
