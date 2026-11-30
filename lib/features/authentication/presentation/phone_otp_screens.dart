import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/language_picker_pill.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../../data/services/firebase_cloud_service.dart';

class PhoneLoginScreen extends ConsumerStatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  ConsumerState<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends ConsumerState<PhoneLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  bool _isStaffMode = false;
  bool _sendingOtp = false;
  bool _showDevOtpFallback = false;
  String? _errorText;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _normalizedPhone() {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return '+$digits';
    return _phoneController.text.trim();
  }

  Future<void> _requestOtp() async {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      setState(() {
        _errorText = 'Please enter a valid 10-digit Indian mobile number.';
      });
      return;
    }
    setState(() {
      _errorText = null;
      _showDevOtpFallback = false;
      _sendingOtp = true;
    });

    final phone = _normalizedPhone();
    final config = ref.read(appConfigProvider);

    try {
      if (config.isFirebaseConfigured) {
        final session = await ref
            .read(firebaseCloudServiceProvider)
            .sendPhoneOtp(phone);
        ref.read(phoneOtpSessionProvider.notifier).setSession(session);
        if (session.autoVerified && mounted) {
          context.go('/register?phone=${Uri.encodeComponent(phone)}');
          return;
        }
      }
      if (mounted) {
        context.push(
          '/otp?phone=${Uri.encodeComponent(phone)}&staff=$_isStaffMode',
        );
      }
    } catch (e) {
      setState(() {
        _errorText = 'OTP request failed: $e';
        _showDevOtpFallback = true;
      });
    } finally {
      if (mounted) setState(() => _sendingOtp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final strings = ref.watch(appStringsProvider);

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      appBar: AppBar(
        backgroundColor: VyaparColors.softCream,
        foregroundColor: VyaparColors.charcoal,
        title: Text(
          strings.loginTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          const LanguagePickerPill(onDarkHeader: false),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: VyaparBadge(
              label: config.isFirebaseConfigured ? 'OTP Live' : 'Dev Auth',
              backgroundColor: VyaparColors.lightAqua,
              icon: Icons.verified_user_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/vyapar_voice_logo.jpg',
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.store_rounded,
                          size: 64,
                          color: VyaparColors.deepTeal,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    strings.namasteDukandar,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: VyaparColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: VyaparColors.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: VyaparColors.lightAqua,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModeTab(
                            label: strings.ownerMode,
                            selected: !_isStaffMode,
                            onTap: () => setState(() => _isStaffMode = false),
                          ),
                        ),
                        Expanded(
                          child: _ModeTab(
                            label: strings.staffMode,
                            selected: _isStaffMode,
                            onTap: () => setState(() => _isStaffMode = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  VyaparCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.mobileNumberLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: VyaparColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const ValueKey('login_phone_input'),
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            prefixText: 'IN  +91   ',
                            prefixStyle: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: VyaparColors.deepTeal,
                              fontSize: 16,
                            ),
                            hintText: '98231 44109',
                            errorText: _errorText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            key: const ValueKey('get_otp_button'),
                            onPressed: _sendingOtp ? null : _requestOtp,
                            icon: _sendingOtp
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.sms_outlined),
                            label: Text(
                              _sendingOtp ? 'Sending...' : strings.getOtp,
                            ),
                          ),
                        ),
                        if (_showDevOtpFallback) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                final phone = _normalizedPhone();
                                ref
                                    .read(phoneOtpSessionProvider.notifier)
                                    .setSession(null);
                                context.push(
                                  '/otp?phone=${Uri.encodeComponent(phone)}&staff=$_isStaffMode&dev=true',
                                );
                              },
                              icon: const Icon(Icons.developer_mode_rounded),
                              label: const Text(
                                'Use Local Dev OTP (482190) Instead',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!config.isFirebaseConfigured)
                    VyaparCard(
                      color: VyaparColors.warningSurface,
                      borderColor: VyaparColors.warning.withValues(alpha: 0.45),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: VyaparColors.charcoal,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Firebase Auth Not Configured Yet',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: VyaparColors.charcoal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Dev OTP mode active (use test code 482190), or explore the Sample Development Store below.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: VyaparColors.charcoal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey('enter_sample_sandbox_btn'),
                      onPressed: () async {
                        await ref
                            .read(shopControllerProvider.notifier)
                            .enterDevelopmentSandbox('+919800000001');
                        if (context.mounted) {
                          context.go('/roles');
                        }
                      },
                      icon: const Icon(Icons.science_outlined),
                      label: Text(strings.openSampleShop),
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

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? VyaparColors.deepTeal : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? VyaparColors.white : VyaparColors.deepTeal,
            ),
          ),
        ),
      ),
    );
  }
}

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.phone,
    this.isStaffLogin = false,
  });

  final String phone;
  final bool isStaffLogin;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  static const String _devVerificationCode = '482190';
  int _resendSeconds = 30;
  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Enter the 6-digit verification code.');
      return;
    }

    final config = ref.read(appConfigProvider);
    final session = ref.read(phoneOtpSessionProvider);
    if (config.isFirebaseConfigured && session != null) {
      try {
        await ref
            .read(firebaseCloudServiceProvider)
            .verifyOtp(session: session, smsCode: code);
      } catch (e) {
        setState(() => _error = 'Verification failed: $e');
        return;
      }
    } else if (code != _devVerificationCode) {
      setState(
        () => _error =
            'Invalid Dev OTP. Use documented test code $_devVerificationCode.',
      );
      return;
    }

    setState(() => _error = null);
    final shopState = ref.read(shopControllerProvider);
    final existingShopsForPhone = shopState.db.shops
        .where((s) => s.ownerPhone == widget.phone)
        .toList();
    final existingMemberForPhone = shopState.db.members
        .where((m) => m.phone == widget.phone)
        .toList();

    if (existingShopsForPhone.isNotEmpty) {
      shopState.db.activeShopId = existingShopsForPhone.first.shopId;
      shopState.db.activePhone = widget.phone;
      await shopState.db.save();
      if (mounted) context.go('/roles');
      return;
    }

    if (existingMemberForPhone.isNotEmpty) {
      shopState.db.activeShopId = existingMemberForPhone.first.shopId;
      shopState.db.activePhone = widget.phone;
      await shopState.db.save();
      if (mounted) context.go('/roles');
      return;
    }

    if (mounted) {
      context.go('/register?phone=${Uri.encodeComponent(widget.phone)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(phoneOtpSessionProvider);
    final isLiveFirebaseOtp = config.isFirebaseConfigured && session != null;

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      appBar: AppBar(
        backgroundColor: VyaparColors.softCream,
        foregroundColor: VyaparColors.charcoal,
        title: const Text(
          'OTP Verification',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VyaparCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const VyaparBadge(
                          label: 'Step 1 of 2 • Phone Verification',
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Verify ${widget.phone}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: VyaparColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isLiveFirebaseOtp
                              ? 'Enter the 6-digit OTP sent via Firebase Phone Auth.'
                              : 'Dev Mode (No SMS required): Enter documented test code $_devVerificationCode to continue.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: VyaparColors.slateMuted,
                          ),
                        ),
                        if (!isLiveFirebaseOtp) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: VyaparColors.lightAqua,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.developer_mode_rounded,
                                  size: 18,
                                  color: VyaparColors.deepTeal,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Dev OTP Code: $_devVerificationCode',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: VyaparColors.darkTeal,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    _otpController.text = _devVerificationCode;
                                  },
                                  child: const Text('Fill'),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          key: const ValueKey('otp_code_input'),
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 8,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '••••••',
                            errorText: _error,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _resendSeconds > 0
                                    ? 'Resend OTP in ${_resendSeconds}s'
                                    : 'Didn\'t receive OTP?',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: VyaparColors.slateMuted,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _resendSeconds == 0
                                  ? _startCooldown
                                  : null,
                              child: const Text('Resend Now'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            key: const ValueKey('verify_otp_button'),
                            onPressed: _verifyOtp,
                            icon: const Icon(Icons.verified_rounded),
                            label: const Text('Verify & Proceed'),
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
