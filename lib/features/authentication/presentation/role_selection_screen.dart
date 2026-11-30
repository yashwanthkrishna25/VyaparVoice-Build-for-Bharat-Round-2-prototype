import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  String? _selectedMemberId;
  final TextEditingController _pinController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _unlockRole(List<ShopMember> members) async {
    final targetId = _selectedMemberId ?? members.first.userId;
    final pin = _pinController.text.trim();
    if (pin.length != 4) {
      setState(() => _error = 'Enter your 4-digit Staff Passcode / PIN.');
      return;
    }

    try {
      final ok = await ref
          .read(shopControllerProvider.notifier)
          .switchMemberWithPin(memberId: targetId, pin: pin);
      if (!ok) {
        setState(() => _error = 'Incorrect PIN. Please check and try again.');
        return;
      }
      if (mounted) context.go('/app');
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopControllerProvider);
    final shop = state.activeShop;
    final members = state.shopMembers;

    if (shop == null || members.isEmpty) {
      return Scaffold(
        body: VyaparEmptyState(
          icon: Icons.storefront_outlined,
          title: 'No Shop Selected',
          message: 'Register a new Dukaan or sign in first.',
          actionLabel: 'Register New Dukaan',
          onAction: () => context.go('/register'),
        ),
      );
    }

    final selectedMember = members.firstWhere(
      (m) => m.userId == _selectedMemberId,
      orElse: () => members.first,
    );

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                VyaparTealHeader(
                  title: shop.name,
                  subtitle: '${shop.city} • Select Your Shop Role',
                  actions: [
                    if (shop.isSampleData)
                      const VyaparBadge(
                        label: 'SAMPLE DATA',
                        backgroundColor: VyaparColors.warningSurface,
                        textColor: VyaparColors.charcoal,
                      ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Tap your profile & enter 4-digit PIN',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: VyaparColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...members.map((member) {
                          final isSelected =
                              member.userId == selectedMember.userId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: VyaparCard(
                              onTap: () => setState(() {
                                _selectedMemberId = member.userId;
                                _error = null;
                              }),
                              color: isSelected
                                  ? VyaparColors.softMintLight
                                  : VyaparColors.white,
                              borderColor: isSelected
                                  ? VyaparColors.deepTeal
                                  : VyaparColors.borderLight,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: isSelected
                                        ? VyaparColors.deepTeal
                                        : VyaparColors.lightAqua,
                                    child: Icon(
                                      _roleIcon(member.role),
                                      color: isSelected
                                          ? VyaparColors.white
                                          : VyaparColors.deepTeal,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${member.role.displayName} • ${member.name}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14.5,
                                                  color: VyaparColors.charcoal,
                                                ),
                                              ),
                                            ),
                                            VyaparBadge(
                                              label: member.role.badgeLabel,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          member.role.subtitle,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: VyaparColors.slateMuted,
                                          ),
                                        ),
                                        if (shop.isSampleData)
                                          Text(
                                            'Sample PIN: ${member.staffPin}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: VyaparColors.deepTeal,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 6),
                        VyaparCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Staff Passcode for ${selectedMember.name}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: VyaparColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                key: const ValueKey('staff_pin_input'),
                                controller: _pinController,
                                keyboardType: TextInputType.number,
                                obscureText: true,
                                maxLength: 4,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 12,
                                ),
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: '••••',
                                  errorText: _error,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  key: const ValueKey('continue_role_button'),
                                  onPressed: () => _unlockRole(members),
                                  icon: const Icon(Icons.lock_open_rounded),
                                  label: Text(
                                    'Continue as ${selectedMember.role.displayName}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: () => context.go('/register'),
                          icon: const Icon(Icons.add_business_outlined),
                          label: const Text(
                            'Register New Dukaan / नई दुकान जोड़ें',
                          ),
                        ),
                      ],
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

  IconData _roleIcon(ShopRole role) {
    return switch (role) {
      ShopRole.owner => Icons.admin_panel_settings_rounded,
      ShopRole.storeManager => Icons.manage_accounts_rounded,
      ShopRole.cashier => Icons.point_of_sale_rounded,
      ShopRole.inventoryManager => Icons.inventory_2_rounded,
      ShopRole.accountant => Icons.calculate_rounded,
    };
  }
}
