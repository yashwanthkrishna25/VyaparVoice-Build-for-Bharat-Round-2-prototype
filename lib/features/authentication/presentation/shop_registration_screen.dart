import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_language.dart';

class ShopRegistrationScreen extends ConsumerStatefulWidget {
  const ShopRegistrationScreen({super.key, this.initialPhone = ''});

  final String initialPhone;

  @override
  ConsumerState<ShopRegistrationScreen> createState() =>
      _ShopRegistrationScreenState();
}

class _ShopRegistrationScreenState
    extends ConsumerState<ShopRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ownerName = TextEditingController();
  late final TextEditingController _phone;
  final _shopName = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _pinCode = TextEditingController();
  final _gstin = TextEditingController();
  final _ownerPin = TextEditingController(text: '1234');

  static const List<String> _categories = [
    'Kirana & Grocery',
    'General Store',
    'Medical / Chemist',
    'Fruits & Vegetables',
    'Garments & Cloth',
    'Electronics & Mobile',
    'Dairy & Bakery',
    'Other Retail',
  ];

  String _selectedCategory = _categories.first;
  VoiceLanguage _selectedLang = VoiceLanguage.hindi;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(text: widget.initialPhone);
    final locale = ref.read(shopControllerProvider).db.preferredLanguageLocale;
    _selectedLang = VoiceLanguage.fromLocale(locale);
  }

  @override
  void dispose() {
    _ownerName.dispose();
    _phone.dispose();
    _shopName.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _pinCode.dispose();
    _gstin.dispose();
    _ownerPin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitError = null);
    try {
      await ref
          .read(shopControllerProvider.notifier)
          .registerNewShop(
            ownerName: _ownerName.text,
            phone: _phone.text,
            shopName: _shopName.text,
            category: _selectedCategory,
            address: _address.text,
            city: _city.text,
            stateName: _state.text,
            pinCode: _pinCode.text,
            preferredLanguageLocale: _selectedLang.localeId,
            gstin: _gstin.text,
            ownerPin: _ownerPin.text,
          );
      if (mounted) context.go('/app');
    } catch (e) {
      setState(() => _submitError = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(_selectedLang);
    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                VyaparTealHeader(
                  title: strings.registerDukaan,
                  subtitle: 'Apni Dukaan Jodein • Step 2 of 2',
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          VyaparCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  key: const ValueKey('reg_owner_name'),
                                  controller: _ownerName,
                                  decoration: const InputDecoration(
                                    labelText: 'Owner Name / मालिक का नाम *',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 2)
                                      ? 'Enter owner name'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  key: const ValueKey('reg_phone'),
                                  controller: _phone,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'Mobile Number *',
                                    hintText: '+919823144109',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 10)
                                      ? 'Enter valid mobile number'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  key: const ValueKey('reg_shop_name'),
                                  controller: _shopName,
                                  decoration: const InputDecoration(
                                    labelText: 'Shop Name / दुकान का नाम *',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 2)
                                      ? 'Enter shop name'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Shop Category / दुकान की श्रेणी',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: VyaparColors.charcoal,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _categories.map((cat) {
                                    final selected = cat == _selectedCategory;
                                    return ChoiceChip(
                                      label: Text(cat),
                                      selected: selected,
                                      selectedColor: VyaparColors.deepTeal,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? VyaparColors.white
                                            : VyaparColors.charcoal,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) => setState(
                                        () => _selectedCategory = cat,
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  key: const ValueKey('reg_address'),
                                  controller: _address,
                                  decoration: const InputDecoration(
                                    labelText: 'Shop Address *',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                      ? 'Enter shop address'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        key: const ValueKey('reg_city'),
                                        controller: _city,
                                        decoration: const InputDecoration(
                                          labelText: 'City *',
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        key: const ValueKey('reg_state'),
                                        controller: _state,
                                        decoration: const InputDecoration(
                                          labelText: 'State *',
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        key: const ValueKey('reg_pincode'),
                                        controller: _pinCode,
                                        keyboardType: TextInputType.number,
                                        maxLength: 6,
                                        decoration: const InputDecoration(
                                          counterText: '',
                                          labelText: 'PIN Code *',
                                        ),
                                        validator: (v) =>
                                            (v == null ||
                                                !RegExp(
                                                  r'^\d{6}$',
                                                ).hasMatch(v.trim()))
                                            ? '6-digit PIN'
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        key: const ValueKey('reg_owner_pin'),
                                        controller: _ownerPin,
                                        keyboardType: TextInputType.number,
                                        maxLength: 4,
                                        obscureText: true,
                                        decoration: const InputDecoration(
                                          counterText: '',
                                          labelText: '4-Digit Owner PIN *',
                                        ),
                                        validator: (v) =>
                                            (v == null ||
                                                !RegExp(
                                                  r'^\d{4}$',
                                                ).hasMatch(v.trim()))
                                            ? '4 digits'
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _gstin,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'GSTIN (Optional)',
                                    hintText: '15-character GSTIN',
                                  ),
                                  validator: (v) {
                                    final text = v?.trim() ?? '';
                                    if (text.isEmpty) return null;
                                    if (text.length != 15) {
                                      return 'GSTIN must be 15 characters';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Voice Assistant Language',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: VyaparColors.charcoal,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  children: VoiceLanguage.values.map((lang) {
                                    return ChoiceChip(
                                      label: Text(lang.nativeName),
                                      selected: _selectedLang == lang,
                                      onSelected: (_) =>
                                          setState(() => _selectedLang = lang),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          if (_submitError != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _submitError!,
                              style: const TextStyle(
                                color: VyaparColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            key: const ValueKey('complete_registration_btn'),
                            onPressed: _submit,
                            icon: const Icon(Icons.rocket_launch_rounded),
                            label: Text(strings.completeRegistration),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
