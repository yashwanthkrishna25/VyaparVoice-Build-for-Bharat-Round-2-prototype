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

/// Central Phase 1 configuration and honest readiness reporting.
///
/// Never assumes Firebase, Gemini, Cloud STT, or TTS are active before being
/// configured and verified.
class AppConfig {
  const AppConfig({
    this.isFirebaseConfigured = false,
    this.isDeviceSttConfigured = false,
    this.isCloudSttConfigured = false,
    this.isGeminiBackendConfigured = false,
    this.isTtsConfigured = false,
    this.isAndroidSdkReady = false,
  });

  final bool isFirebaseConfigured;
  final bool isDeviceSttConfigured;
  final bool isCloudSttConfigured;
  final bool isGeminiBackendConfigured;
  final bool isTtsConfigured;
  final bool isAndroidSdkReady;

  bool get isPreviewModeOnly =>
      !isFirebaseConfigured || !isGeminiBackendConfigured;

  List<IntegrationStatusItem> get integrationChecklist => [
        IntegrationStatusItem(
          name: 'Voice UI & State Machine',
          phaseLabel: 'Phase 1',
          isConfigured: true,
          summary:
              'Multilingual UI, bounded state machine, and manual transcript fallback active.',
        ),
        IntegrationStatusItem(
          name: 'Device Speech-to-Text (speech_to_text)',
          phaseLabel: 'Phase 2',
          isConfigured: isDeviceSttConfigured,
          summary: isDeviceSttConfigured
              ? 'Device STT ready for te-IN, hi-IN, en-IN.'
              : 'Pending Phase 2 package wiring & Android device testing.',
        ),
        IntegrationStatusItem(
          name: 'Gemini AI Intent Backend',
          phaseLabel: 'Phase 4',
          isConfigured: isGeminiBackendConfigured,
          summary: isGeminiBackendConfigured
              ? 'Cloud Function intent parser connected.'
              : 'Using local Phase 1 preview parser. Gemini Cloud Function pending.',
        ),
        IntegrationStatusItem(
          name: 'Firebase Auth, Firestore & Functions',
          phaseLabel: 'Phase 6',
          isConfigured: isFirebaseConfigured,
          summary: isFirebaseConfigured
              ? 'Firebase connected with shop-scoped ledger.'
              : 'Pending flutterfire configure & Firebase project initialization.',
        ),
        IntegrationStatusItem(
          name: 'Text-to-Speech (Cloud / Local TTS)',
          phaseLabel: 'Phase 7',
          isConfigured: isTtsConfigured,
          summary: isTtsConfigured
              ? 'Voice responses active in selected language.'
              : 'Pending flutter_tts / Google Cloud TTS integration.',
        ),
        IntegrationStatusItem(
          name: 'Cloud STT V2 & Audio Storage',
          phaseLabel: 'Phase 8',
          isConfigured: isCloudSttConfigured,
          summary: isCloudSttConfigured
              ? 'Google Cloud STT V2 pipeline active.'
              : 'Pending Firebase Storage & Cloud STT V2 backend.',
        ),
        IntegrationStatusItem(
          name: 'Android SDK Toolchain',
          phaseLabel: 'Environment',
          isConfigured: isAndroidSdkReady,
          summary: isAndroidSdkReady
              ? 'Android SDK detected.'
              : 'Android SDK missing at ANDROID_HOME; required before device builds.',
        ),
      ];
}

