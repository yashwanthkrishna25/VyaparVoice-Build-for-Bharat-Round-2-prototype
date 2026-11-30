import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_intent.dart';

class OwnerSettingsScreen extends ConsumerWidget {
  const OwnerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    final shop = state.activeShop;
    final canManageSettings = state.can(AppPermission.manageShopSettings);

    if (!canManageSettings || shop == null) {
      return Scaffold(
        backgroundColor: VyaparColors.softCream,
        appBar: AppBar(title: const Text('Owner Settings & Security')),
        body: const VyaparEmptyState(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Owner Access Only',
          message:
              'Only the Shop Owner can access settlement accounts, security settings, and emergency terminal lock.',
        ),
      );
    }

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Column(
          children: [
            VyaparTealHeader(
              title: 'Owner Settings & Security',
              subtitle: '${shop.name} • ${shop.category}',
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  VyaparCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Settlement Accounts',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Bank: ${shop.settlementBankName} (•••• ${shop.settlementAccountMasked})',
                        ),
                        Text('Merchant UPI: ${shop.settlementUpiId}'),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _showEditSettlementDialog(context, ref, shop),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Update Settlement Account'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  VyaparCard(
                    color: shop.terminalsLocked
                        ? VyaparColors.errorSurface
                        : VyaparColors.white,
                    borderColor: shop.terminalsLocked
                        ? VyaparColors.error
                        : VyaparColors.borderLight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Emergency Terminal Lock',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: VyaparColors.error,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Instantly block all non-owner staff actions across POS, Khata, and Inventory.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: VyaparColors.slateMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            key: const ValueKey('emergency_lock_btn'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: shop.terminalsLocked
                                  ? VyaparColors.success
                                  : VyaparColors.error,
                            ),
                            onPressed: () => ref
                                .read(shopControllerProvider.notifier)
                                .toggleEmergencyTerminalLock(),
                            icon: Icon(
                              shop.terminalsLocked
                                  ? Icons.lock_open_rounded
                                  : Icons.lock_rounded,
                            ),
                            label: Text(
                              shop.terminalsLocked
                                  ? 'Unlock Staff Terminals'
                                  : '1-Tap Lock All Staff Terminals',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Live Staff Activity Audit Log',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  ...state.shopAuditLogs
                      .take(20)
                      .map(
                        (log) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: VyaparCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${log.action} • ${log.actorName}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        log.targetSummary,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: VyaparColors.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (log.amountPaise != null)
                                      Text(
                                        formatInrFromPaise(log.amountPaise!),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: VyaparColors.deepTeal,
                                        ),
                                      ),
                                    Text(
                                      DateFormat(
                                        'hh:mm a',
                                      ).format(log.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
    );
  }

  Future<void> _showEditSettlementDialog(
    BuildContext context,
    WidgetRef ref,
    dynamic shop,
  ) async {
    final bankCtrl = TextEditingController(
      text: shop.settlementBankName as String,
    );
    final accCtrl = TextEditingController(
      text: shop.settlementAccountMasked as String,
    );
    final upiCtrl = TextEditingController(text: shop.settlementUpiId as String);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Settlement Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: bankCtrl,
              decoration: const InputDecoration(labelText: 'Bank Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: accCtrl,
              decoration: const InputDecoration(labelText: 'Last 4 Digits'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: upiCtrl,
              decoration: const InputDecoration(labelText: 'Merchant UPI ID'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ref
                  .read(shopControllerProvider.notifier)
                  .updateSettlementAccounts(
                    bankName: bankCtrl.text,
                    accountMasked: accCtrl.text,
                    upiId: upiCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
