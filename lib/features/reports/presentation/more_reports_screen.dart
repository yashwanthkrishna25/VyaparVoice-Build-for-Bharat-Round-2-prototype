import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/language_picker_pill.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../pos/presentation/bill_receipt_and_customizer.dart';
import '../../voice/domain/models/voice_intent.dart';
import '../../voice/presentation/widgets/setup_status_sheet.dart';
import 'upi_soundbox_sheet.dart';

class MoreReportsScreen extends ConsumerWidget {
  const MoreReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final config = ref.watch(appConfigProvider);

    return Column(
      children: [
        VyaparTealHeader(
          title: strings.reportsTitle,
          subtitle:
              '${state.activeMember?.name ?? ""} • ${state.activeMember?.role.displayName ?? ""}',
          actions: const [LanguagePickerPill(onDarkHeader: true)],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              VyaparCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.businessSummary,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SummaryRow(
                      strings.todaysTotalSales,
                      formatInrFromPaise(state.todayTotalSalesPaise),
                    ),
                    _SummaryRow(
                      'Total Sales Revenue',
                      formatInrFromPaise(state.totalRevenuePaise),
                    ),
                    _SummaryRow(
                      strings.lenaBaaki,
                      formatInrFromPaise(state.totalCustomerUdhaarPaise),
                    ),
                    _SummaryRow(
                      strings.denaBaaki,
                      formatInrFromPaise(state.totalSupplierPayablesPaise),
                    ),
                    _SummaryRow(
                      strings.qaExpenses,
                      formatInrFromPaise(state.totalExpensesPaise),
                    ),
                    _SummaryRow(
                      'Inventory Valuation',
                      formatInrFromPaise(state.totalInventoryValuationPaise),
                    ),
                    if (state.can(AppPermission.viewProfitMargins))
                      _SummaryRow(
                        'Est. Operating Profit',
                        formatInrFromPaise(state.estimatedOperatingProfitPaise),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              VyaparCard(
                child: Row(
                  children: [
                    Icon(
                      state.isOnline
                          ? Icons.sync_rounded
                          : Icons.cloud_off_rounded,
                      color: VyaparColors.deepTeal,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sync Queue (${state.pendingSyncCount} pending / ${state.shopSyncQueue.length} local)',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            state.lastSyncMessage ??
                                (state.isFirebaseConnected
                                    ? 'Ready to sync with Firestore.'
                                    : 'Persisted locally; Firebase not configured yet.'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: VyaparColors.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await ref
                            .read(shopControllerProvider.notifier)
                            .retryOfflineSyncQueue();
                        if (context.mounted) {
                          final msg =
                              ref
                                  .read(shopControllerProvider)
                                  .lastSyncMessage ??
                              'Sync status checked.';
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(msg)));
                        }
                      },
                      child: const Text('Sync'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                strings.shopModules,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              _ModuleTile(
                icon: Icons.translate_rounded,
                title: strings.changeLanguage,
                subtitle:
                    '${strings.language.nativeName} (${strings.language.localeId})',
                enabled: true,
                onTap: () => showLanguageSelectorSheet(context, ref),
              ),
              _ModuleTile(
                icon: Icons.inventory_2_outlined,
                title: strings.qaInventory,
                subtitle:
                    '${state.shopProducts.length} SKUs • ${state.lowStockProducts.length} low',
                enabled: state.can(AppPermission.viewProducts),
                onTap: () => context.push('/inventory'),
              ),
              _ModuleTile(
                icon: Icons.receipt_long_outlined,
                title: strings.qaExpenses,
                subtitle: formatInrFromPaise(state.totalExpensesPaise),
                enabled: state.can(AppPermission.recordExpense),
                onTap: () => context.push('/expenses'),
              ),
              _ModuleTile(
                icon: Icons.local_shipping_outlined,
                title: strings.qaSuppliers,
                subtitle: '${state.shopSuppliers.length} suppliers',
                enabled: state.can(AppPermission.manageSuppliers),
                onTap: () => context.push('/suppliers'),
              ),
              _ModuleTile(
                icon: Icons.groups_outlined,
                title: 'Staff & Role Management',
                subtitle: '${state.shopMembers.length} staff accounts',
                enabled: state.can(AppPermission.manageStaff),
                onTap: () => context.push('/staff'),
              ),
              _ModuleTile(
                icon: Icons.calculate_outlined,
                title: 'Accountant / Munim Dashboard',
                subtitle: 'Profit, aging & GST summaries',
                enabled: state.can(AppPermission.viewAccounting),
                onTap: () => context.push('/accountant'),
              ),
              _ModuleTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Owner Settings & Security',
                subtitle: 'Settlements, audit logs & terminal lock',
                enabled: state.can(AppPermission.manageShopSettings),
                onTap: () => context.push('/owner-settings'),
              ),
              _ModuleTile(
                icon: Icons.receipt_rounded,
                title: 'Customize Shop Bill Template',
                subtitle: 'One-time shop name, logo, GST, UPI QR & edit',
                enabled: state.can(AppPermission.createSale),
                onTap: () => showBillTemplateCustomizerDialog(context, ref),
              ),
              _ModuleTile(
                icon: Icons.campaign_rounded,
                title: 'UPI Soundbox & Payment Apps',
                subtitle: 'PhonePe, Paytm, GPay, FamPay & AI alerts',
                enabled: state.can(AppPermission.createSale),
                onTap: () => showUpiSoundboxSheet(context, ref),
              ),
              _ModuleTile(
                icon: Icons.tune_rounded,
                title: 'Engine & Firebase Readiness',
                subtitle: config.isFirebaseConfigured
                    ? 'Firebase Connected'
                    : 'Local Storage Active • Check setup',
                enabled: true,
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: VyaparColors.white,
                  builder: (_) => SetupStatusSheet(config: config),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.go('/roles'),
                      icon: const Icon(Icons.switch_account_rounded),
                      label: Text(strings.switchRole),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(shopControllerProvider.notifier)
                            .logout();
                        if (context.mounted) context.go('/login');
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(strings.signOut),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: VyaparColors.slateMuted),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: VyaparColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: VyaparCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: enabled ? onTap : null,
          child: Row(
            children: [
              Icon(icon, color: VyaparColors.deepTeal),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: VyaparColors.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                enabled ? Icons.chevron_right_rounded : Icons.lock_outline,
                color: VyaparColors.slateMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
