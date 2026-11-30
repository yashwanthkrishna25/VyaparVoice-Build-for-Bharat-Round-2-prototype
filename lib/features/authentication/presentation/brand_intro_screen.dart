import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_language.dart';

/// Animated startup brand splash showing the VyaparVoice logo animation for
/// ~2.2 seconds before routing straight to Dashboard (when already logged in)
/// or Language Selection (for first-time users).
class BrandIntroScreen extends ConsumerStatefulWidget {
  const BrandIntroScreen({super.key});

  @override
  ConsumerState<BrandIntroScreen> createState() => _BrandIntroScreenState();
}

class _BrandIntroScreenState extends ConsumerState<BrandIntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _textFade;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
    _bootAndNavigate();
  }

  Future<void> _bootAndNavigate() async {
    await ref.read(shopControllerProvider.notifier).initialize();
    if (!mounted) return;
    _navTimer = Timer(const Duration(milliseconds: 2800), _goNext);
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final state = ref.read(shopControllerProvider);
    if (state.isAuthenticated) {
      context.go('/app');
    } else {
      context.go('/language');
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(
      shopControllerProvider.select((s) => s.db.preferredLanguageLocale),
    );
    final strings = AppStrings.of(VoiceLanguage.fromLocale(locale));

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              VyaparColors.deepTeal,
              VyaparColors.darkTeal,
              Color(0xFF032D2F),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return FadeTransition(
                        opacity: _logoFade,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: VyaparColors.white,
                              borderRadius: BorderRadius.circular(34),
                              boxShadow: [
                                BoxShadow(
                                  color: VyaparColors.tangerineOrange
                                      .withValues(
                                        alpha: 0.35 * _logoFade.value,
                                      ),
                                  blurRadius: 36,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: Image.asset(
                                'assets/images/vyapar_voice_logo.jpg',
                                width: 124,
                                height: 124,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox(
                                  width: 124,
                                  height: 124,
                                  child: Icon(
                                    Icons.storefront_rounded,
                                    size: 84,
                                    color: VyaparColors.deepTeal,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  FadeTransition(
                    opacity: _textFade,
                    child: Column(
                      children: [
                        const Text(
                          'VyaparVoice',
                          style: TextStyle(
                            color: VyaparColors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Bolo • Becho • Badhao',
                          style: TextStyle(
                            color: VyaparColors.tangerineOrange,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(7, (idx) {
                            return AnimatedBuilder(
                              animation: _controller,
                              builder: (_, _) {
                                final phase =
                                    (_controller.value * 3.14159 * 2) +
                                    idx * 0.7;
                                final barHeight =
                                    8.0 +
                                    ((idx % 3) + 1) *
                                        5.0 *
                                        (0.5 + 0.5 * ((phase % 3.14) / 3.14));
                                return Container(
                                  width: 4,
                                  height: barHeight,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: VyaparColors.tangerineOrange
                                        .withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                );
                              },
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          strings.promise,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: VyaparColors.white.withValues(alpha: 0.84),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: 140,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: AnimatedBuilder(
                              animation: _controller,
                              builder: (_, _) => LinearProgressIndicator(
                                minHeight: 4,
                                value: _controller.value,
                                backgroundColor: VyaparColors.white.withValues(
                                  alpha: 0.16,
                                ),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  VyaparColors.tangerineOrange,
                                ),
                              ),
                            ),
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
