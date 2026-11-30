import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_language.dart';

class SplashLanguageScreen extends ConsumerStatefulWidget {
  const SplashLanguageScreen({super.key});

  @override
  ConsumerState<SplashLanguageScreen> createState() =>
      _SplashLanguageScreenState();
}

class _SplashLanguageScreenState extends ConsumerState<SplashLanguageScreen> {
  VoiceLanguage _selected = VoiceLanguage.hindi;
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    _initStore();
  }

  Future<void> _initStore() async {
    final controller = ref.read(shopControllerProvider.notifier);
    await controller.initialize();
    if (!mounted) return;
    final state = ref.read(shopControllerProvider);
    _selected = VoiceLanguage.fromLocale(state.db.preferredLanguageLocale);
    setState(() => _booting = false);
    if (state.isAuthenticated) {
      context.go('/app');
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final strings = AppStrings.of(_selected);

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _booting
                ? const Center(
                    child: CircularProgressIndicator(
                      color: VyaparColors.deepTeal,
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                VyaparColors.deepTeal,
                                VyaparColors.darkTeal,
                              ],
                            ),
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(32),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: VyaparColors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: VyaparShadows.tealGlow,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Image.asset(
                                    'assets/images/vyapar_voice_logo.jpg',
                                    width: 96,
                                    height: 96,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.storefront_rounded,
                                      size: 72,
                                      color: VyaparColors.deepTeal,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'VyaparVoice',
                                style: TextStyle(
                                  color: VyaparColors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Bolo • Becho • Badhao',
                                style: TextStyle(
                                  color: VyaparColors.tangerineOrange,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                strings.promise,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: VyaparColors.white.withValues(
                                    alpha: 0.85,
                                  ),
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.selectLanguageTitle,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: VyaparColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                strings.selectLanguageSubtitle,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: VyaparColors.slateMuted,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ...VoiceLanguage.values.map((lang) {
                                final isSelected = _selected == lang;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: VyaparCard(
                                    onTap: () async {
                                      setState(() => _selected = lang);
                                      await ref
                                          .read(shopControllerProvider.notifier)
                                          .setPreferredLanguage(lang.localeId);
                                    },
                                    color: isSelected
                                        ? VyaparColors.softMintLight
                                        : VyaparColors.white,
                                    borderColor: isSelected
                                        ? VyaparColors.deepTeal
                                        : VyaparColors.borderLight,
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 22,
                                          backgroundColor: isSelected
                                              ? VyaparColors.deepTeal
                                              : VyaparColors.lightAqua,
                                          child: Text(
                                            lang.shortCode,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: isSelected
                                                  ? VyaparColors.white
                                                  : VyaparColors.deepTeal,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '${lang.nativeName} (${lang.englishName})',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 15.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: VyaparColors
                                                            .charcoal,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '“${lang.samplePrompt}”',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      VyaparColors.slateMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          isSelected
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          color: isSelected
                                              ? VyaparColors.tangerineOrange
                                              : VyaparColors.slateMuted,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  key: const ValueKey('continue_language_btn'),
                                  onPressed: () async {
                                    await ref
                                        .read(shopControllerProvider.notifier)
                                        .setPreferredLanguage(
                                          _selected.localeId,
                                        );
                                    if (context.mounted) {
                                      context.go('/login');
                                    }
                                  },
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: Text(strings.continueBtn),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  key: const ValueKey('instant_voice_demo_btn'),
                                  onPressed: () async {
                                    final ctrl = ref.read(
                                      shopControllerProvider.notifier,
                                    );
                                    await ctrl.setPreferredLanguage(
                                      _selected.localeId,
                                    );
                                    await ctrl.enterDevelopmentSandbox(
                                      '+919800000001',
                                    );
                                    if (context.mounted) {
                                      context.go('/app');
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.mic_rounded,
                                    color: VyaparColors.tangerineOrange,
                                  ),
                                  label: Text(
                                    strings.tr(
                                      en: 'Instant Voice Demo (No Login Needed)',
                                      hi: 'तुरंत वॉइस डेमो शुरू करें (बिना लॉगिन)',
                                      te: 'తక్షణ వాయిస్ డెమో (లాగిన్ లేకుండా)',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: VyaparBadge(
                                  label: config.isFirebaseConfigured
                                      ? 'Firebase Cloud Connected'
                                      : 'Local Persistent Mode (Firebase not configured)',
                                  backgroundColor: config.isFirebaseConfigured
                                      ? VyaparColors.successSurface
                                      : VyaparColors.warningSurface,
                                  textColor: VyaparColors.charcoal,
                                  icon: config.isFirebaseConfigured
                                      ? Icons.cloud_done_rounded
                                      : Icons.storage_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
